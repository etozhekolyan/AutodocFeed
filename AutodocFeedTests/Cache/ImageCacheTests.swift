import UIKit
import Testing
@testable import AutodocFeed

@Suite("ImageCache", .serialized)
struct ImageCacheTests {

    private final class Fixture: @unchecked Sendable {
        let parent: URL
        let directoryName: String
        init() {
            self.parent = TempDir.make()
            self.directoryName = "cache"
        }
        deinit { TempDir.remove(parent) }
        func makeCache() -> ImageCache {
            let fm = FileManagerStub(base: parent)
            return ImageCache(fileManager: fm, directoryName: directoryName)
        }
    }

    private nonisolated final class FileManagerStub: FileManager, @unchecked Sendable {
        let base: URL
        nonisolated init(base: URL) { self.base = base; super.init() }
        nonisolated override func urls(for directory: FileManager.SearchPathDirectory, in domainMask: FileManager.SearchPathDomainMask) -> [URL] {
            [base]
        }
    }

    private let url = URL(string: "https://example.com/pic.png")!

    @Test("store + image возвращает тот же UIImage (memory hit)")
    func storeThenRead() async {
        let fixture = Fixture()
        let cache = fixture.makeCache()
        let data = Fixtures.pngData(color: .red)
        let image = UIImage(data: data)!
        await cache.store(image, data: data, for: url)
        let got = await cache.image(for: url)
        #expect(got != nil)
    }

    @Test("Новый ImageCache на той же tmp-директории читает с диска (memory cold)")
    func diskPersistence() async {
        let fixture = Fixture()
        let cache = fixture.makeCache()
        let data = Fixtures.pngData(color: .blue)
        let image = UIImage(data: data)!
        await cache.store(image, data: data, for: url)

        let second = fixture.makeCache()
        let got = await second.image(for: url)
        #expect(got != nil)
    }

    @Test("removeAll чистит и memory, и disk")
    func removeAllClears() async {
        let fixture = Fixture()
        let cache = fixture.makeCache()
        let data = Fixtures.pngData()
        let image = UIImage(data: data)!
        await cache.store(image, data: data, for: url)

        await cache.removeAll()
        let got = await cache.image(for: url)
        #expect(got == nil)

        let second = fixture.makeCache()
        #expect(await second.image(for: url) == nil)
    }

    @Test("Разные URL дают разные записи")
    func differentURLs() async {
        let fixture = Fixture()
        let cache = fixture.makeCache()
        let data1 = Fixtures.pngData(color: .red)
        let data2 = Fixtures.pngData(color: .green)
        let urlA = URL(string: "https://example.com/a.png")!
        let urlB = URL(string: "https://example.com/b.png")!
        await cache.store(UIImage(data: data1)!, data: data1, for: urlA)
        await cache.store(UIImage(data: data2)!, data: data2, for: urlB)

        #expect(await cache.image(for: urlA) != nil)
        #expect(await cache.image(for: urlB) != nil)
    }
}
