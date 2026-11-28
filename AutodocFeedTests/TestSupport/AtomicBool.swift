import Foundation

final class AtomicBool: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Bool

    init(_ initial: Bool = false) {
        self.value = initial
    }

    var current: Bool {
        lock.withLock { value }
    }

    @discardableResult
    func trySet() -> Bool {
        lock.withLock {
            if value { return false }
            value = true
            return true
        }
    }

    func set(_ new: Bool) {
        lock.withLock { value = new }
    }
}
