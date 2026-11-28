import Foundation
import Testing
@testable import AutodocFeed

@MainActor
@Suite("NewsListViewModel")
struct NewsListViewModelTests {

    private func makeVM(
        pageSize: Int = 5,
        mock: MockNewsService,
        articleCache: ArticleCaching = MockArticleCache()
    ) -> NewsListViewModel {
        NewsListViewModel(service: mock, articleCache: articleCache, pageSize: pageSize)
    }

    @Test("Initial load, success: .idle → .loading → .loaded; items наполнились")
    func initialSuccess() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { page, size in
            Fixtures.newsResponse(pageSize: size, totalCount: 50, startingId: (page - 1) * size + 1)
        }
        let vm = makeVM(mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.state == .loaded } }
        #expect(vm.items.count == 5)
        #expect(vm.items.first?.id == 1)
    }

    @Test("Initial load, пустой ответ → .empty")
    func initialEmpty() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { _, _ in NewsResponse(news: [], totalCount: 0) }
        let vm = makeVM(mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.state == .empty } }
        #expect(vm.items.isEmpty)
    }

    @Test("Initial load, APIError → .error с userMessage")
    func initialError() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { _, _ in throw APIError.http(status: 500) }
        let vm = makeVM(mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil {
            await MainActor.run {
                if case .error = vm.state { return true }
                return false
            }
        }
        if case .error(let message) = vm.state {
            #expect(message == APIError.http(status: 500).userMessage)
        } else {
            Issue.record("state не .error: \(vm.state)")
        }
    }

    @Test("Refresh заменяет items и сбрасывает страницу")
    func refreshReplacesItems() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { page, size in
            let start = (page - 1) * size + 1
            return Fixtures.newsResponse(pageSize: size, totalCount: 50, startingId: start)
        }
        let vm = makeVM(mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.state == .loaded } }
        #expect(vm.items.first?.id == 1)

        mock.onFetchNews = { _, size in Fixtures.newsResponse(pageSize: size, totalCount: 50, startingId: 999) }
        vm.refresh()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.items.first?.id == 999 } }
        #expect(vm.isRefreshing == false)
    }

    @Test("loadMoreIfNeeded ниже порога не вызывает сервис")
    func loadMoreBelowThreshold() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { page, size in
            Fixtures.newsResponse(pageSize: size, totalCount: 50, startingId: (page - 1) * size + 1)
        }
        let vm = makeVM(mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.state == .loaded } }
        let initialCalls = mock.feedCalls.count
        vm.loadMoreIfNeeded(currentIndex: 0)
        try await Task.sleep(nanoseconds: 100_000_000)
        #expect(mock.feedCalls.count == initialCalls)
    }

    @Test("loadMoreIfNeeded на пороге вызывает fetch")
    func loadMoreTriggers() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { page, size in
            Fixtures.newsResponse(pageSize: size, totalCount: 50, startingId: (page - 1) * size + 1)
        }
        let vm = makeVM(pageSize: 5, mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.items.count == 5 } }

        vm.loadMoreIfNeeded(currentIndex: 4)
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.items.count == 10 } }
        #expect(mock.feedCalls.count == 2)
    }

    @Test("loadMore дедуплицирует items по id")
    func loadMoreDedup() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { page, size in
            Fixtures.newsResponse(pageSize: size, totalCount: 100, startingId: 1)
        }
        let vm = makeVM(pageSize: 5, mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.state == .loaded } }
        #expect(vm.items.count == 5)

        vm.loadMoreIfNeeded(currentIndex: 4)
        try await Task.sleep(nanoseconds: 300_000_000)
        #expect(vm.items.count == 5)
    }

    @Test("canLoadMore=false — loadMore не вызывает сервис")
    func canLoadMoreBlocksFetch() async throws {
        let mock = MockNewsService()
        mock.onFetchNews = { _, size in
            NewsResponse(
                news: (0..<size).map { Fixtures.newsItem(id: $0 + 1) },
                totalCount: size
            )
        }
        let vm = makeVM(pageSize: 5, mock: mock)
        vm.loadInitial()
        try await AsyncHelpers.waitUntil { await MainActor.run { vm.state == .loaded } }
        #expect(vm.items.count == 5)
        #expect(vm.canLoadMore == false)

        let before = mock.feedCalls.count
        vm.loadMoreIfNeeded(currentIndex: 4)
        try await Task.sleep(nanoseconds: 100_000_000)
        #expect(mock.feedCalls.count == before)
    }

    @Test("Refresh во время loadInitial отменяет первую задачу")
    func refreshCancelsInitial() async throws {
        let mock = MockNewsService()
        let firstTriggered = AtomicBool()
        mock.onFetchNews = { page, size in
            if page == 1 && firstTriggered.trySet() {
                try await Task.sleep(nanoseconds: 1_000_000_000)
                try Task.checkCancellation()
            }
            return Fixtures.newsResponse(pageSize: size, totalCount: 50, startingId: (page - 1) * size + 1)
        }
        let vm = makeVM(mock: mock)
        vm.loadInitial()
        try await Task.sleep(nanoseconds: 50_000_000)
        vm.refresh()
        try await AsyncHelpers.waitUntil(timeout: 3.0) {
            await MainActor.run { vm.state == .loaded }
        }
        #expect(vm.items.count == 5)
    }
}
