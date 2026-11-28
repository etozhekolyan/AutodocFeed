import Foundation
import Testing
@testable import AutodocFeed

@Suite("Endpoint")
struct EndpointTests {

    private let base = URL(string: "https://api.example.com")!

    @Test("Пустой path возвращает baseURL")
    func emptyPath() {
        let endpoint = Endpoint(baseURL: base, path: [])
        #expect(endpoint.url() == base)
    }

    @Test("Path сегменты конкатенируются")
    func pathSegments() {
        let endpoint = Endpoint(baseURL: base, path: ["v1", "news", "42"])
        #expect(endpoint.url()?.absoluteString == "https://api.example.com/v1/news/42")
    }

    @Test("queryItems попадают в URL")
    func queryItems() {
        let endpoint = Endpoint(
            baseURL: base,
            path: ["search"],
            queryItems: [URLQueryItem(name: "q", value: "swift"), URLQueryItem(name: "page", value: "2")]
        )
        let url = endpoint.url()
        let components = URLComponents(url: url!, resolvingAgainstBaseURL: false)!
        #expect(components.path == "/search")
        #expect(components.queryItems?.contains(URLQueryItem(name: "q", value: "swift")) == true)
        #expect(components.queryItems?.contains(URLQueryItem(name: "page", value: "2")) == true)
    }

    @Test("По умолчанию метод GET")
    func defaultMethod() {
        let endpoint = Endpoint(baseURL: base, path: ["x"])
        #expect(endpoint.method == .get)
    }

    @Test("Headers сохраняются")
    func headers() {
        let endpoint = Endpoint(baseURL: base, path: ["x"], headers: ["X-Token": "abc"])
        #expect(endpoint.headers["X-Token"] == "abc")
    }
}
