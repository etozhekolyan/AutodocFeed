import Foundation
@testable import AutodocFeed

@MainActor
final class MockArticleCache: ArticleCaching {
    private var storage: [String: NSAttributedString] = [:]
    private(set) var storeCalls: [String] = []
    private(set) var removeAllCalls: Int = 0

    func attributedString(for key: String) -> NSAttributedString? {
        storage[key]
    }

    func store(_ value: NSAttributedString, for key: String) {
        storage[key] = value
        storeCalls.append(key)
    }

    func removeAll() {
        storage.removeAll()
        removeAllCalls += 1
    }

    func seed(_ value: NSAttributedString, for key: String) {
        storage[key] = value
    }
}
