import Foundation
@testable import AutodocFeed

final class MockNewsService: NewsServiceProtocol, @unchecked Sendable {
    typealias FeedHandler = @Sendable (_ page: Int, _ pageSize: Int) async throws -> NewsResponse
    typealias ArticleHandler = @Sendable (_ urlPath: String) async throws -> NewsArticleDetail

    private let lock = NSLock()
    private var _feedHandler: FeedHandler?
    private var _articleHandler: ArticleHandler?
    private var _feedCalls: [(page: Int, pageSize: Int)] = []
    private var _articleCalls: [String] = []

    var onFetchNews: FeedHandler? {
        get { lock.withLock { _feedHandler } }
        set { lock.withLock { _feedHandler = newValue } }
    }

    var onFetchArticle: ArticleHandler? {
        get { lock.withLock { _articleHandler } }
        set { lock.withLock { _articleHandler = newValue } }
    }

    var feedCalls: [(page: Int, pageSize: Int)] {
        lock.withLock { _feedCalls }
    }

    var articleCalls: [String] {
        lock.withLock { _articleCalls }
    }

    func fetchNews(page: Int, pageSize: Int) async throws -> NewsResponse {
        lock.withLock { _feedCalls.append((page, pageSize)) }
        guard let handler = onFetchNews else { throw APIError.badURL }
        return try await handler(page, pageSize)
    }

    func fetchArticle(urlPath: String) async throws -> NewsArticleDetail {
        lock.withLock { _articleCalls.append(urlPath) }
        guard let handler = onFetchArticle else { throw APIError.badURL }
        return try await handler(urlPath)
    }
}
