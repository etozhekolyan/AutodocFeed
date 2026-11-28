import UIKit
import Testing
@testable import AutodocFeed

@MainActor
@Suite("ImageLoader", .serialized)
struct ImageLoaderTests {

    private let url = URL(string: "https://example.com/image.png")!

    private func http(_ status: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
    }

    init() {
        MockURLProtocol.reset()
    }

    @Test("Cache hit: URLProtocol не вызывается")
    func cacheHit() async throws {
        let data = Fixtures.pngData()
        let image = UIImage(data: data)!
        let cache = MockImageCache()
        await cache.seed(image, for: url)

        let loader = ImageLoader(session: .stubbed(), cache: cache)
        let got = try await loader.image(for: url)
        #expect(got.size.width > 0)
        #expect(MockURLProtocol.observedRequests.isEmpty)
    }

    @Test("Cache miss: сеть вызывается, cache.store тоже")
    func cacheMiss() async throws {
        let data = Fixtures.pngData()
        MockURLProtocol.handler = { _ in (self.http(200), data) }
        let cache = MockImageCache()
        let loader = ImageLoader(session: .stubbed(), cache: cache)

        _ = try await loader.image(for: url)
        #expect(MockURLProtocol.observedRequests.count == 1)
        let storeCount = await cache.storeCalls.count
        #expect(storeCount == 1)
    }

    @Test("HTTP 500 → APIError.http")
    func httpError() async {
        MockURLProtocol.handler = { _ in (self.http(500), Data()) }
        let loader = ImageLoader(session: .stubbed(), cache: MockImageCache())
        await #expect(throws: APIError.http(status: 500)) {
            _ = try await loader.image(for: self.url)
        }
    }

    @Test("Не-image data → APIError.decoding")
    func decodingError() async {
        MockURLProtocol.handler = { _ in (self.http(200), Data("garbage".utf8)) }
        let loader = ImageLoader(session: .stubbed(), cache: MockImageCache())
        await #expect(throws: APIError.decoding) {
            _ = try await loader.image(for: self.url)
        }
    }

    @Test("In-flight dedup: 2 concurrent запроса → 1 network hit")
    func inFlightDedup() async throws {
        let data = Fixtures.pngData()
        MockURLProtocol.handler = { _ in
            Thread.sleep(forTimeInterval: 0.05)
            return (self.http(200), data)
        }
        let loader = ImageLoader(session: .stubbed(), cache: MockImageCache())

        async let a = loader.image(for: url)
        async let b = loader.image(for: url)
        _ = try await (a, b)

        #expect(MockURLProtocol.observedRequests.count == 1)
    }

    @Test("Разные URL — разные запросы")
    func distinctURLs() async throws {
        let data = Fixtures.pngData()
        MockURLProtocol.handler = { _ in (self.http(200), data) }
        let loader = ImageLoader(session: .stubbed(), cache: MockImageCache())
        let urlA = URL(string: "https://example.com/a.png")!
        let urlB = URL(string: "https://example.com/b.png")!

        async let a = loader.image(for: urlA)
        async let b = loader.image(for: urlB)
        _ = try await (a, b)

        #expect(MockURLProtocol.observedRequests.count == 2)
    }

    @Test("prefetch кикает загрузку без ожидания")
    func prefetch() async throws {
        let data = Fixtures.pngData()
        MockURLProtocol.handler = { _ in (self.http(200), data) }
        let cache = MockImageCache()
        let loader = ImageLoader(session: .stubbed(), cache: cache)

        loader.prefetch([url])

        try await AsyncHelpers.waitUntil {
            let count = await cache.storeCalls.count
            return count == 1
        }
    }
}
