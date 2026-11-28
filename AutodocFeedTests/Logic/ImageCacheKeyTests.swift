import Foundation
import Testing
@testable import AutodocFeed

@Suite("ImageCache.key")
struct ImageCacheKeyTests {

    @Test("Детерминированность для одного URL")
    func deterministic() {
        let url = URL(string: "https://example.com/image.png")!
        #expect(ImageCache.key(for: url) == ImageCache.key(for: url))
    }

    @Test("Разные URL дают разные ключи")
    func distinct() {
        let a = URL(string: "https://example.com/image-a.png")!
        let b = URL(string: "https://example.com/image-b.png")!
        #expect(ImageCache.key(for: a) != ImageCache.key(for: b))
    }

    @Test("Формат — 64 hex-символа lowercase")
    func format() throws {
        let url = URL(string: "https://example.com/image.png")!
        let key = ImageCache.key(for: url)
        let regex = try Regex("^[0-9a-f]{64}$")
        #expect(key.wholeMatch(of: regex) != nil)
    }

    @Test("URL с query и fragment меняют ключ")
    func querySensitive() {
        let plain = URL(string: "https://example.com/image.png")!
        let withQuery = URL(string: "https://example.com/image.png?v=2")!
        #expect(ImageCache.key(for: plain) != ImageCache.key(for: withQuery))
    }
}
