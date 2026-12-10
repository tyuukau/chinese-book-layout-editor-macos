import Foundation

enum NativeRenderWorkerError: LocalizedError {
    case workerBinaryNotFound(String)
    case payloadTooLarge
    case workerExitedUnexpectedly(String)
    case protocolError(String)
    case workerError(String)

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
        }
    }
}

/// Direct Swift IPC client for `server/native/build/render-worker` (HarfBuzz + Cairo + QPDF).
/// Speaks the exact 4-byte big-endian length-prefixed JSON protocol from `server/native_worker.py`
/// with zero Python dependency.
actor NativeRenderWorkerClient {
    static let shared = NativeRenderWorkerClient()
    private static let maxFrameBytes = 64 * 1024 * 1024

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

    func close() {
        if let proc = process {
            if proc.isRunning {
                proc.terminate()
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
    ) throws {
        let sceneJSON = try JSONSerialization.jsonObject(with: sceneData)
        let encodedFonts = try jsonObject(from: fonts)
        let request: [String: Any] = [
            "op": "pdf",
            "resolved": false,
            "scene": sceneJSON,
            "fonts": encodedFonts,
            "output": outputURL.standardizedFileURL.path
        ]
        _ = try call(request: request, engineRoot: engineRoot)
    }

    func exportSVG(
        sceneData: Data,
        fonts: [String: ResolvedFontSpec],
        pages: [(pageIndex: Int, outputURL: URL)],
        background: String = "#ffffff",
        engineRoot: URL?
    ) throws {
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
        _ = try call(request: request, engineRoot: engineRoot)
    }

    func call(request: [String: Any], engineRoot: URL?) throws -> [String: Any] {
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

            var lengthBE = UInt32(payloadData.count).bigEndian
            let headerData = Data(bytes: &lengthBE, count: 4)
            try stdinHandle.write(contentsOf: headerData)
            try stdinHandle.write(contentsOf: payloadData)

            while true {
                let responseHeader = try readExactly(4, from: stdoutHandle)
                let responseLength = responseHeader.withUnsafeBytes { raw -> Int in
                    Int(UInt32(bigEndian: raw.load(as: UInt32.self)))
                }
                guard responseLength > 0, responseLength <= Self.maxFrameBytes else {
                    throw NativeRenderWorkerError.protocolError("Invalid frame length \(responseLength).")
                }
                let responseData = try readExactly(responseLength, from: stdoutHandle)
                guard let json = try JSONSerialization.jsonObject(with: responseData) as? [String: Any] else {
                    throw NativeRenderWorkerError.protocolError("Non-object JSON response from worker.")
                }

                // Skip intermediate progress frames if streamed
                if json["progress"] != nil && json["ok"] == nil && json["error"] == nil {
                    continue
                }

                if let errorMessage = json["error"] as? String {
                    throw NativeRenderWorkerError.workerError(errorMessage)
                }
                if let ok = json["ok"] as? Bool, !ok {
                    throw NativeRenderWorkerError.workerError("Native render-worker reported failure.")
                }
                return json
            }
        } catch let workerErr as NativeRenderWorkerError {
            if case .workerError = workerErr {
                throw workerErr
            }
            close()
            throw workerErr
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

        try proc.run()
        self.process = proc
        self.stdinHandle = stdinPipe.fileHandleForWriting
        self.stdoutHandle = stdoutPipe.fileHandleForReading
        self.stderrHandle = stderrPipe.fileHandleForReading
        self.activeExecutablePath = executableURL.path
    }

    private func readExactly(_ count: Int, from handle: FileHandle) throws -> Data {
        var buffer = Data()
        buffer.reserveCapacity(count)
        while buffer.count < count {
            guard let chunk = try handle.read(upToCount: count - buffer.count), !chunk.isEmpty else {
                let stderrData = (try? stderrHandle?.readToEnd()) ?? nil
                let stderrMsg = stderrData.flatMap { String(data: $0, encoding: .utf8) }?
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
