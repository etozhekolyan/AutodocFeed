import Foundation
import Testing
@testable import AutodocFeed

@Suite("NewsEndpoint")
struct NewsEndpointTests {

    @Test("feed с корректными параметрами строит URL")
    func feedValid() {
        let endpoint = NewsEndpoint.feed(page: 1, pageSize: 15)
        #expect(endpoint?.url()?.absoluteString == "https://webapi.autodoc.ru/api/news/1/15")
    }

    @Test("feed с page=0 возвращает nil")
    func feedInvalidPage() {
        #expect(NewsEndpoint.feed(page: 0, pageSize: 15) == nil)
    }

    @Test("feed с pageSize=0 возвращает nil")
    func feedInvalidPageSize() {
        #expect(NewsEndpoint.feed(page: 1, pageSize: 0) == nil)
    }

    @Test("article с нормальным путём")
    func articleBasic() {
        let endpoint = NewsEndpoint.article(urlPath: "/2024/foo-bar")
        #expect(endpoint?.url()?.absoluteString == "https://webapi.autodoc.ru/api/news/item/2024/foo-bar")
    }

    @Test("article с пустым путём")
    func articleEmpty() {
        #expect(NewsEndpoint.article(urlPath: "") == nil)
    }

    @Test("article с лишними слешами игнорирует пустые сегменты")
    func articleMultipleSlashes() {
        let endpoint = NewsEndpoint.article(urlPath: "///foo///bar///")
        #expect(endpoint?.url()?.absoluteString == "https://webapi.autodoc.ru/api/news/item/foo/bar")
    }

    @Test("article со слешом в начале/конце")
    func articleTrimmedSlashes() {
        let endpoint = NewsEndpoint.article(urlPath: "/foo/bar/")
        #expect(endpoint?.url()?.absoluteString == "https://webapi.autodoc.ru/api/news/item/foo/bar")
    }
}
