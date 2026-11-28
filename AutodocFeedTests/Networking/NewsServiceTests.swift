import Foundation
import Testing
@testable import AutodocFeed

@Suite("NewsService")
struct NewsServiceTests {

    @Test("fetchNews строит endpoint /api/news/{page}/{pageSize}")
    func fetchNewsEndpoint() async throws {
        let client = MockHTTPClient()
        client.handler = { _, _ in NewsResponse(news: [], totalCount: 0) }
        let service = NewsService(client: client)
        _ = try await service.fetchNews(page: 2, pageSize: 15)
        let endpoint = client.recordedCalls.first
        #expect(endpoint?.url()?.absoluteString == "https://webapi.autodoc.ru/api/news/2/15")
    }

    @Test("fetchNews с page=0 → badURL без обращения к client")
    func fetchNewsInvalidPage() async {
        let client = MockHTTPClient()
        let service = NewsService(client: client)
        await #expect(throws: APIError.badURL) {
            _ = try await service.fetchNews(page: 0, pageSize: 15)
        }
        #expect(client.recordedCalls.isEmpty)
    }

    @Test("fetchNews с pageSize=0 → badURL")
    func fetchNewsInvalidPageSize() async {
        let service = NewsService(client: MockHTTPClient())
        await #expect(throws: APIError.badURL) {
            _ = try await service.fetchNews(page: 1, pageSize: 0)
        }
    }

    @Test("fetchArticle строит endpoint /api/news/item/…")
    func fetchArticleEndpoint() async throws {
        let client = MockHTTPClient()
        client.handler = { _, _ in
            NewsArticleDetail(
                id: 1, title: "", description: "", text: "",
                publishedDate: Fixtures.sampleDate, url: "",
                fullUrl: URL(string: "https://example.com")!,
                titleImageUrl: nil, categoryType: ""
            )
        }
        let service = NewsService(client: client)
        _ = try await service.fetchArticle(urlPath: "/2024/foo")
        let endpoint = client.recordedCalls.first
        #expect(endpoint?.url()?.absoluteString == "https://webapi.autodoc.ru/api/news/item/2024/foo")
    }

    @Test("fetchArticle с пустым путём → badURL")
    func fetchArticleEmpty() async {
        let service = NewsService(client: MockHTTPClient())
        await #expect(throws: APIError.badURL) {
            _ = try await service.fetchArticle(urlPath: "")
        }
    }

    @Test("Декодер передаётся наружу (newsDecoder — с кастомной стратегией дат)")
    func decoderIsNewsDecoder() async throws {
        let client = MockHTTPClient()
        var receivedStrategy = false
        client.handler = { _, decoder in
            if case .custom = decoder.dateDecodingStrategy {
                receivedStrategy = true
            }
            return NewsResponse(news: [], totalCount: 0)
        }
        let service = NewsService(client: client)
        _ = try await service.fetchNews(page: 1, pageSize: 1)
        #expect(receivedStrategy)
    }
}
