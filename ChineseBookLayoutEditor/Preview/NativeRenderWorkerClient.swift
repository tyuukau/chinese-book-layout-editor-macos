import Darwin
import Foundation
import os

enum NativeRenderWorkerError: LocalizedError {
    case workerBinaryNotFound(String)
    case payloadTooLarge
    case workerExitedUnexpectedly(String)
    case protocolError(String)
    case workerError(String)
    case timedOut(TimeInterval)

    var errorDescription: String? {
        switch self {
        case .workerBinaryNotFound(let enginePath):
            "Native render-worker binary is not built. Run `make -C \(enginePath)/server/native` to enable native PDF and vector SVG export."
        case .payloadTooLarge:
            "Scene payload exceeds the 64 MiB transport limit."
        case .workerExitedUnexpectedly(let detail):
            detail.isEmpty ? "Native render-worker exited unexpectedly." : detail
        case .protocolError(let msg):
            "Native render-worker protocol error: \(msg)"
        case .workerError(let msg):
            msg
        case .timedOut(let seconds):
            "Native render-worker timed out after \(Int(seconds))s."
        }
    }
}

/// Direct Swift IPC client for `server/native/build/render-worker` (HarfBuzz + Cairo + QPDF).
/// Speaks the exact 4-byte big-endian length-prefixed JSON protocol from `server/native_worker.py`
/// with zero Python dependency.
actor NativeRenderWorkerClient {
    static let shared = NativeRenderWorkerClient()
    private static let maxFrameBytes = 64 * 1024 * 1024
    private static let maxStderrBytes = 64 * 1024
    private static let defaultTimeoutSeconds: TimeInterval = 120

    private let ioQueue = DispatchQueue(label: "com.tyuukau.woodblock.render-worker-io", qos: .userInitiated)
    private let activeProcessBox = OSAllocatedUnfairLock<Process?>(initialState: nil)
    private let stderrBuffer = OSAllocatedUnfairLock<Data>(initialState: Data())

    private var process: Process?
    private var stdinHandle: FileHandle?
    private var stdoutHandle: FileHandle?
    private var stderrHandle: FileHandle?
    private var activeExecutablePath: String?

    static func workerURL(engineRoot: URL?) -> URL? {
        let bundledHelper = Bundle.main.bundleURL
            .appendingPathComponent("Contents/Helpers/render-worker")
        if FileManager.default.isExecutableFile(atPath: bundledHelper.path) {
            return bundledHelper
        }
        if let repoWorker = engineRoot?.appendingPathComponent("server/native/build/render-worker"),
           FileManager.default.isExecutableFile(atPath: repoWorker.path) {
            return repoWorker
        }
        return nil
    }

    static func isAvailable(engineRoot: URL?) -> Bool {
        workerURL(engineRoot: engineRoot) != nil
    }

    /// Synchronously terminates any running worker process (safe to call from `applicationWillTerminate`).
    nonisolated func terminateImmediately() {
        let proc = activeProcessBox.withLock { current -> Process? in
            let p = current
            current = nil
            return p
        }
        guard let proc, proc.isRunning else { return }
        proc.terminate()
        let pid = proc.processIdentifier
        if pid > 0 {
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.5) {
                if proc.isRunning {
                    _ = Darwin.kill(pid, SIGKILL)
                }
            }
        }
    }

    func close() {
        stderrHandle?.readabilityHandler = nil
        if let proc = process {
            activeProcessBox.withLock { current in
                if current === proc {
                    current = nil
                }
            }
            if proc.isRunning {
                proc.terminate()
                let pid = proc.processIdentifier
                if pid > 0 {
                    DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1.0) {
                        if proc.isRunning {
                            _ = Darwin.kill(pid, SIGKILL)
                        }
                    }
                }
            }
            process = nil
        }
        try? stdinHandle?.close()
        try? stdoutHandle?.close()
        try? stderrHandle?.close()
        stdinHandle = nil
        stdoutHandle = nil
        stderrHandle = nil
        activeExecutablePath = nil
    }

    func exportPDF(
        sceneData: Data,
        fonts: [String: ResolvedFontSpec],
        outputURL: URL,
        engineRoot: URL?
    ) async throws {
        let sceneJSON = try JSONSerialization.jsonObject(with: sceneData)
        let encodedFonts = try jsonObject(from: fonts)
        let request: [String: Any] = [
            "op": "pdf",
            "resolved": false,
            "scene": sceneJSON,
            "fonts": encodedFonts,
            "output": outputURL.standardizedFileURL.path
        ]
        _ = try await call(request: request, engineRoot: engineRoot)
    }

    func exportSVG(
        sceneData: Data,
        fonts: [String: ResolvedFontSpec],
        pages: [(pageIndex: Int, outputURL: URL)],
        background: String = "#ffffff",
        engineRoot: URL?
    ) async throws {
        let sceneJSON = try JSONSerialization.jsonObject(with: sceneData)
        let encodedFonts = try jsonObject(from: fonts)
        let pagesPayload: [[String: Any]] = pages.map { item in
            [
                "pageIndex": item.pageIndex,
                "output": item.outputURL.standardizedFileURL.path
            ]
        }
        let request: [String: Any] = [
            "op": "svg",
            "resolved": false,
            "scene": sceneJSON,
            "fonts": encodedFonts,
            "pages": pagesPayload,
            "background": background
        ]
        _ = try await call(request: request, engineRoot: engineRoot)
    }

    func call(
        request: [String: Any],
        engineRoot: URL?,
        timeoutSeconds: TimeInterval = NativeRenderWorkerClient.defaultTimeoutSeconds
    ) async throws -> [String: Any] {
        try Task.checkCancellation()

        guard let binaryURL = Self.workerURL(engineRoot: engineRoot) else {
            throw NativeRenderWorkerError.workerBinaryNotFound(engineRoot?.path ?? "Woodblock.app/Contents/Helpers")
        }

        let payloadData = try JSONSerialization.data(withJSONObject: request, options: [])
        guard payloadData.count <= Self.maxFrameBytes else {
            throw NativeRenderWorkerError.payloadTooLarge
        }

        do {
            try ensureRunning(executableURL: binaryURL)
            guard let stdinHandle, let stdoutHandle else {
                throw NativeRenderWorkerError.workerExitedUnexpectedly("Worker pipes unavailable.")
            }

            let responseData = try await performExchangeOffPool(
                payloadData: payloadData,
                stdinHandle: stdinHandle,
                stdoutHandle: stdoutHandle,
                timeoutSeconds: timeoutSeconds
            )

            guard let json = try JSONSerialization.jsonObject(with: responseData) as? [String: Any] else {
                throw NativeRenderWorkerError.protocolError("Non-object JSON response from worker.")
            }
            if let errorMessage = json["error"] as? String {
                throw NativeRenderWorkerError.workerError(errorMessage)
            }
            if let ok = json["ok"] as? Bool, !ok {
                throw NativeRenderWorkerError.workerError("Native render-worker reported failure.")
            }
            return json
        } catch let workerErr as NativeRenderWorkerError {
            if case .workerError = workerErr {
                throw workerErr
            }
            close()
            throw workerErr
        } catch is CancellationError {
            close()
            throw CancellationError()
        } catch {
            close()
            throw NativeRenderWorkerError.workerExitedUnexpectedly(error.localizedDescription)
        }
    }

    // MARK: - Helpers

    private func ensureRunning(executableURL: URL) throws {
        if let proc = process, proc.isRunning, activeExecutablePath == executableURL.path {
            return
        }
        close()

        let proc = Process()
        proc.executableURL = executableURL
        let stdinPipe = Pipe()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        proc.standardInput = stdinPipe
        proc.standardOutput = stdoutPipe
        proc.standardError = stderrPipe

        stderrBuffer.withLock { $0.removeAll(keepingCapacity: false) }
        let stderrReader = stderrPipe.fileHandleForReading
        let bufferLock = stderrBuffer
        let maxStderr = Self.maxStderrBytes
        stderrReader.readabilityHandler = { handle in
            let chunk = handle.availableData
            if chunk.isEmpty {
                handle.readabilityHandler = nil
                return
            }
            bufferLock.withLock { buf in
                buf.append(chunk)
                if buf.count > maxStderr {
                    buf.removeFirst(buf.count - maxStderr)
                }
            }
        }

        try proc.run()
        self.process = proc
        self.activeProcessBox.withLock { $0 = proc }
        self.stdinHandle = stdinPipe.fileHandleForWriting
        self.stdoutHandle = stdoutPipe.fileHandleForReading
        self.stderrHandle = stderrReader
        self.activeExecutablePath = executableURL.path
    }

    private func performExchangeOffPool(
        payloadData: Data,
        stdinHandle: FileHandle,
        stdoutHandle: FileHandle,
        timeoutSeconds: TimeInterval
    ) async throws -> Data {
        let queue = ioQueue
        let bufferLock = stderrBuffer
        let maxFrame = Self.maxFrameBytes

        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let finished = OSAllocatedUnfairLock(initialState: false)
                let completeOnce: @Sendable (Result<Data, Error>) -> Void = { result in
                    let shouldResume = finished.withLock { done -> Bool in
                        if done { return false }
                        done = true
                        return true
                    }
                    guard shouldResume else { return }
                    continuation.resume(with: result)
                }

                let timeoutTask = Task.detached(priority: .userInitiated) { [weak self] in
                    try? await Task.sleep(nanoseconds: UInt64(max(1.0, timeoutSeconds) * 1_000_000_000))
                    guard !Task.isCancelled else { return }
                    let timedOut = finished.withLock { done -> Bool in
                        if done { return false }
                        done = true
                        return true
                    }
                    guard timedOut else { return }
                    self?.terminateImmediately()
                    continuation.resume(throwing: NativeRenderWorkerError.timedOut(timeoutSeconds))
                }

                queue.async {
                    defer { timeoutTask.cancel() }
                    do {
                        var lengthBE = UInt32(payloadData.count).bigEndian
                        let headerData = Data(bytes: &lengthBE, count: 4)
                        try stdinHandle.write(contentsOf: headerData)
                        try stdinHandle.write(contentsOf: payloadData)

                        while true {
                            let responseHeader = try Self.readExactly(4, from: stdoutHandle, stderrBuffer: bufferLock)
                            let responseLength = responseHeader.withUnsafeBytes { raw -> Int in
                                Int(UInt32(bigEndian: raw.load(as: UInt32.self)))
                            }
                            guard responseLength > 0, responseLength <= maxFrame else {
                                throw NativeRenderWorkerError.protocolError("Invalid frame length \(responseLength).")
                            }
                            let responseData = try Self.readExactly(responseLength, from: stdoutHandle, stderrBuffer: bufferLock)
                            guard let json = try JSONSerialization.jsonObject(with: responseData) as? [String: Any] else {
                                throw NativeRenderWorkerError.protocolError("Non-object JSON response from worker.")
                            }
                            // Skip intermediate progress frames if streamed
                            if json["progress"] != nil && json["ok"] == nil && json["error"] == nil {
                                continue
                            }
                            completeOnce(.success(responseData))
                            return
                        }
                    } catch {
                        completeOnce(.failure(error))
                    }
                }
            }
        } onCancel: {
            self.terminateImmediately()
        }
    }

    private static func readExactly(
        _ count: Int,
        from handle: FileHandle,
        stderrBuffer: OSAllocatedUnfairLock<Data>
    ) throws -> Data {
        var buffer = Data()
        buffer.reserveCapacity(count)
        while buffer.count < count {
            guard let chunk = try handle.read(upToCount: count - buffer.count), !chunk.isEmpty else {
                let stderrData = stderrBuffer.withLock { $0 }
                let stderrMsg = String(data: stderrData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                throw NativeRenderWorkerError.workerExitedUnexpectedly(stderrMsg)
            }
            buffer.append(chunk)
        }
        return buffer
    }

    private func jsonObject<T: Encodable>(from value: T) throws -> Any {
        let data = try JSONEncoder().encode(value)
        return try JSONSerialization.jsonObject(with: data)
    }
}
