import UIKit
@testable import AutodocFeed

actor MockImageCache: ImageCaching {
    private var storage: [URL: UIImage] = [:]
    private(set) var storeCalls: [(URL, Int)] = []
    private(set) var removeAllCalls: Int = 0

    init(initial: [URL: UIImage] = [:]) {
        self.storage = initial
    }

    func image(for url: URL) -> UIImage? {
        storage[url]
    }

    func store(_ image: UIImage, data: Data, for url: URL) {
        storage[url] = image
        storeCalls.append((url, data.count))
    }

    func removeAll() {
        storage.removeAll()
        removeAllCalls += 1
    }

    func seed(_ image: UIImage, for url: URL) {
        storage[url] = image
    }

    func count() -> Int { storage.count }
}
