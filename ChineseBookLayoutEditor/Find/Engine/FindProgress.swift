//
//  FindProgress.swift
//  Adapted from CotEditor (Apache License 2.0, © 2022-2026 1024jp)
//

import Observation
import Synchronization

@Observable
final class FindProgress: Sendable {
    enum State: Sendable {
        case processing
        case finished
        case cancelled

        var isTerminated: Bool {
            switch self {
            case .processing: false
            case .finished, .cancelled: true
            }
        }
    }

    private struct Storage {
        var state: State = .processing
        var count: Int = 0
        var completedUnit: Int = 0
        var cancellationHandler: (@Sendable () -> Void)?
    }

    private let storage: Mutex<Storage> = .init(.init())
    private let scope: Range<Int>

    init(scope: Range<Int>) {
        self.scope = scope
    }

    var state: State {
        access(keyPath: \.state)
        return storage.withLock(\.state)
    }

    var count: Int {
        storage.withLock(\.count)
    }

    var fractionCompleted: Double {
        storage.withLock { storage in
            if storage.state == .finished || scope.isEmpty {
                return 1
            }
            return max(0, min(1, Double(storage.completedUnit) / Double(scope.count)))
        }
    }

    func perform<Success: Sendable>(
        _ operation: @escaping @Sendable () async throws(CancellationError) -> Success
    ) async -> Result<Success, CancellationError> {
        let (task, isCancelled) = storage.withLock { storage -> (Task<Result<Success, CancellationError>, Never>, Bool) in
            let task = Task.detached(priority: .userInitiated) { () -> Result<Success, CancellationError> in
                do {
                    return .success(try await operation())
                } catch {
                    return .failure(CancellationError())
                }
            }
            storage.cancellationHandler = task.cancel
            return (task, storage.state == .cancelled)
        }

        if isCancelled {
            task.cancel()
        }

        return await withTaskCancellationHandler(operation: { await task.value }, onCancel: task.cancel)
    }

    func cancel() {
        let cancellationHandler = withMutation(keyPath: \.state) {
            storage.withLock { storage -> (@Sendable () -> Void)? in
                storage.state = .cancelled
                return storage.cancellationHandler
            }
        }
        cancellationHandler?()
    }

    func finish() {
        withMutation(keyPath: \.state) {
            storage.withLock { $0.state = .finished }
        }
    }

    func incrementCount() {
        storage.withLock { $0.count += 1 }
    }

    func updateCompletedUnit(to unit: Int) {
        storage.withLock { $0.completedUnit = unit - scope.lowerBound }
    }
}
