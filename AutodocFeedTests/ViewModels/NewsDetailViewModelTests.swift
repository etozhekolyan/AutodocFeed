import Foundation
import Testing
@testable import AutodocFeed

@MainActor
@Suite("NewsDetailViewModel")
struct NewsDetailViewModelTests {

    private func makeVM(mock: MockNewsService, cache: ArticleCaching = MockArticleCache()) -> NewsDetailViewModel {
        NewsDetailViewModel(preview: Fixtures.newsItem(), service: mock, cache: cache)
    }

    private func detail(text: String) -> NewsArticleDetail {
        NewsArticleDetail(
            id: 1, title: "T", description: "D", text: text,
            publishedDate: Fixtures.sampleDate, url: "/news/1",
            fullUrl: URL(string: "https://example.com/news/1")!,
            titleImageUrl: nil, categoryType: "C"
        )
    }

    @Test("load: .loading → .loaded(attributed) с непустым текстом")
    func loadSuccess() async throws {
        let mock = MockNewsService()
        mock.onFetchArticle = { _ in self.detail(text: "<p>Hello</p>") }
        let vm = makeVM(mock: mock)
        vm.load()
        try await AsyncHelpers.waitUntil {
            await MainActor.run {
                if case .loaded = vm.state { return true }
                return false
            }
        }
        if case .loaded(let attributed) = vm.state {
            #expect(attributed.string.contains("Hello"))
        }
    }

    @Test("load: APIError → .error с userMessage")
    func loadError() async throws {
        let mock = MockNewsService()
        mock.onFetchArticle = { _ in throw APIError.decoding }
        let vm = makeVM(mock: mock)
        vm.load()
        try await AsyncHelpers.waitUntil {
            await MainActor.run {
                if case .error = vm.state { return true }
                return false
            }
        }
        if case .error(let message) = vm.state {
            #expect(message == APIError.decoding.userMessage)
        }
    }

    @Test("CancellationError → state остаётся .loading (ранний return)")
    func cancellationKeepsLoading() async throws {
        let mock = MockNewsService()
        mock.onFetchArticle = { _ in throw CancellationError() }
        let vm = makeVM(mock: mock)
        vm.load()
        try await Task.sleep(nanoseconds: 200_000_000)
        #expect(vm.state == .loading)
    }

    @Test("Повторный load() отменяет предыдущую задачу")
    func secondLoadCancelsFirst() async throws {
        let mock = MockNewsService()
        let firstStarted = AtomicBool()
        let detail = self.detail(text: "final")
        mock.onFetchArticle = { _ in
            if firstStarted.trySet() {
                try await Task.sleep(nanoseconds: 1_000_000_000)
                try Task.checkCancellation()
            }
            return detail
        }
        let vm = makeVM(mock: mock)
        vm.load()
        try await Task.sleep(nanoseconds: 50_000_000)
        vm.load()
        try await AsyncHelpers.waitUntil(timeout: 3.0) {
            await MainActor.run {
                if case .loaded = vm.state { return true }
                return false
            }
        }
        if case .loaded(let attributed) = vm.state {
            #expect(attributed.string.contains("final"))
        }
    }

    @Test("preview возвращает инжектированный NewsItem")
    func previewPassthrough() {
        let item = Fixtures.newsItem(id: 42, title: "X")
        let vm = NewsDetailViewModel(preview: item, service: MockNewsService(), cache: MockArticleCache())
        #expect(vm.preview.id == 42)
        #expect(vm.preview.title == "X")
    }
}
