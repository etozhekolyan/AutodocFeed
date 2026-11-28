import Foundation
import Testing
@testable import AutodocFeed

@Suite("URLSessionHTTPClient", .serialized)
struct URLSessionHTTPClientTests {

    private func makeClient() -> URLSessionHTTPClient {
        URLSessionHTTPClient(session: .stubbed())
    }

    private func http(_ status: Int, url: URL) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: nil)!
    }

    init() {
        MockURLProtocol.reset()
    }

    @Test("200 + valid JSON → декодированный ответ")
    func successDecodes() async throws {
        let url = URL(string: "https://example.com/feed")!
        let body = Data(Fixtures.newsResponseJSON.utf8)
        MockURLProtocol.handler = { request in
            (self.http(200, url: request.url!), body)
        }
        let endpoint = Endpoint(baseURL: url, path: [])
        let response: NewsResponse = try await makeClient().send(endpoint, decoder: .newsDecoder)
        #expect(response.news.count == 2)
    }

    @Test("404 → APIError.http(status:)")
    func httpError404() async {
        MockURLProtocol.handler = { request in
            (self.http(404, url: request.url!), Data())
        }
        let endpoint = Endpoint(baseURL: URL(string: "https://example.com/x")!, path: [])
        await #expect(throws: APIError.http(status: 404)) {
            let _: NewsResponse = try await self.makeClient().send(endpoint, decoder: .newsDecoder)
        }
    }

    @Test("500 → APIError.http(status:)")
    func httpError500() async {
        MockURLProtocol.handler = { request in
            (self.http(500, url: request.url!), Data())
        }
        let endpoint = Endpoint(baseURL: URL(string: "https://example.com/x")!, path: [])
        await #expect(throws: APIError.http(status: 500)) {
            let _: NewsResponse = try await self.makeClient().send(endpoint, decoder: .newsDecoder)
        }
    }

    @Test("URLError(.timedOut) → APIError.transport")
    func transportTimedOut() async {
        MockURLProtocol.handler = { _ in throw URLError(.timedOut) }
        let endpoint = Endpoint(baseURL: URL(string: "https://example.com/x")!, path: [])
        do {
            let _: NewsResponse = try await makeClient().send(endpoint, decoder: .newsDecoder)
            Issue.record("ожидался throw")
        } catch let APIError.transport(error) {
            #expect(error.code == .timedOut)
        } catch {
            Issue.record("неожиданная ошибка: \(error)")
        }
    }

    @Test("URLError(.cancelled) → APIError.cancelled")
    func cancelled() async {
        MockURLProtocol.handler = { _ in throw URLError(.cancelled) }
        let endpoint = Endpoint(baseURL: URL(string: "https://example.com/x")!, path: [])
        await #expect(throws: APIError.cancelled) {
            let _: NewsResponse = try await self.makeClient().send(endpoint, decoder: .newsDecoder)
        }
    }

    @Test("200 + невалидный JSON → APIError.decoding")
    func decodingError() async {
        MockURLProtocol.handler = { request in
            (self.http(200, url: request.url!), Data("not json".utf8))
        }
        let endpoint = Endpoint(baseURL: URL(string: "https://example.com/x")!, path: [])
        await #expect(throws: APIError.decoding) {
            let _: NewsResponse = try await self.makeClient().send(endpoint, decoder: .newsDecoder)
        }
    }

    @Test("HTTP-метод GET, Accept и custom headers передаются")
    func requestShape() async throws {
        let url = URL(string: "https://example.com")!
        let body = Data(Fixtures.newsResponseJSON.utf8)
        MockURLProtocol.handler = { request in
            (self.http(200, url: request.url!), body)
        }
        let endpoint = Endpoint(
            baseURL: url,
            path: ["api", "x"],
            method: .get,
            headers: ["X-Token": "abc"]
        )
        let _: NewsResponse = try await makeClient().send(endpoint, decoder: .newsDecoder)
        let captured = MockURLProtocol.observedRequests.last
        #expect(captured?.httpMethod == "GET")
        #expect(captured?.value(forHTTPHeaderField: "Accept") == "application/json")
        #expect(captured?.value(forHTTPHeaderField: "X-Token") == "abc")
        #expect(captured?.url?.absoluteString == "https://example.com/api/x")
    }

    @Test("queryItems попадают в итоговый URL запроса")
    func queryItemsPropagate() async throws {
        let body = Data(Fixtures.newsResponseJSON.utf8)
        MockURLProtocol.handler = { request in
            (self.http(200, url: request.url!), body)
        }
        let endpoint = Endpoint(
            baseURL: URL(string: "https://example.com")!,
            path: ["q"],
            queryItems: [URLQueryItem(name: "k", value: "v")]
        )
        let _: NewsResponse = try await makeClient().send(endpoint, decoder: .newsDecoder)
        let captured = MockURLProtocol.observedRequests.last
        #expect(captured?.url?.query?.contains("k=v") == true)
    }
}
