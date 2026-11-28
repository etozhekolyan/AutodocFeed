import Foundation
import Combine

enum AsyncHelpers {
    static func collect<P: Publisher>(
        _ publisher: P,
        count: Int,
        timeout: TimeInterval = 2.0
    ) async throws -> [P.Output] where P.Failure == Never, P.Output: Sendable {
        try await withThrowingTaskGroup(of: [P.Output].self) { group in
            group.addTask {
                await withCheckedContinuation { continuation in
                    var collected: [P.Output] = []
                    var cancellable: AnyCancellable?
                    var resumed = false
                    cancellable = publisher.sink { value in
                        collected.append(value)
                        if collected.count >= count, !resumed {
                            resumed = true
                            cancellable?.cancel()
                            continuation.resume(returning: collected)
                        }
                    }
                    _ = cancellable
                }
            }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                throw TimeoutError(message: "collect(\(count)) timed out after \(timeout)s")
            }
            guard let first = try await group.next() else {
                throw TimeoutError(message: "task group empty")
            }
            group.cancelAll()
            return first
        }
    }

    static func waitUntil(
        timeout: TimeInterval = 2.0,
        interval: TimeInterval = 0.02,
        condition: @escaping @Sendable () async -> Bool
    ) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if await condition() { return }
            try await Task.sleep(nanoseconds: UInt64(interval * 1_000_000_000))
        }
        throw TimeoutError(message: "waitUntil timed out after \(timeout)s")
    }
}

struct TimeoutError: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}
