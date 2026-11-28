//
//  NewsDetailViewModel.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation
import Combine
import UIKit

/// Состояние экрана деталей.
/// `NSAttributedString` в `.loaded` — уже отрендеренное тело статьи, готовое к показу.
enum NewsDetailState: Equatable {
    case loading
    case loaded(NSAttributedString)
    case error(String)

    /// Своё `==` вместо авто-synthesis нужно потому, что `NSAttributedString` — классовый тип,
    /// и стандартное сравнение по ссылке приводило бы к ложным "изменениям" у Combine.
    static func == (lhs: NewsDetailState, rhs: NewsDetailState) -> Bool {
        switch (lhs, rhs) {
        case (.loading, .loading): return true
        case (.loaded(let a), .loaded(let b)): return a.isEqual(to: b)
        case (.error(let a), .error(let b)): return a == b
        default: return false
        }
    }
}

/// Протокол VM экрана деталей.
/// `preview` отдаётся синхронно — это объект, с которого мы пришли со списка,
/// он нужен уже на `viewDidLoad` для немедленного показа заголовка/картинки без ожидания сети.
@MainActor
protocol NewsDetailViewModelProtocol: AnyObject {
    var preview: NewsItem { get }
    var statePublisher: AnyPublisher<NewsDetailState, Never> { get }
    /// Запрашивает полное тело статьи и отрендеривает его.
    func load()
}

/// VM экрана деталей.
///
/// Логика загрузки:
/// 1. Смотрим в `ArticleCaching` — если статья уже отрисована, сразу `loaded` без запроса в сеть.
/// 2. Иначе переходим в `loading`, запрашиваем HTML, рендерим через `HTMLRenderer`,
///    кладём в кэш и переходим в `loaded`.
/// 3. На ошибке — `.error`; контроллер покажет оффлайн-фолбэк в виде `preview.description`.
@MainActor
final class NewsDetailViewModel: NewsDetailViewModelProtocol {
    let preview: NewsItem

    @Published private(set) var state: NewsDetailState = .loading

    var statePublisher: AnyPublisher<NewsDetailState, Never> { $state.eraseToAnyPublisher() }

    private let service: NewsServiceProtocol
    private let cache: ArticleCaching
    private var task: Task<Void, Never>?

    init(preview: NewsItem, service: NewsServiceProtocol, cache: ArticleCaching) {
        self.preview = preview
        self.service = service
        self.cache = cache
    }

    func load() {
        task?.cancel()
        if let cached = cache.attributedString(for: preview.url) {
            state = .loaded(cached)
            return
        }
        state = .loading
        task = Task { [weak self] in
            await self?.performLoad()
        }
    }

    private func performLoad() async {
        do {
            let article = try await service.fetchArticle(urlPath: preview.url)
            if Task.isCancelled { return }
            let attributed = HTMLRenderer.attributedString(fromHTML: article.text)
            cache.store(attributed, for: preview.url)
            state = .loaded(attributed)
        } catch is CancellationError {
            return
        } catch let apiError as APIError where apiError == .cancelled {
            return
        } catch let apiError as APIError {
            state = .error(apiError.userMessage)
        } catch {
            state = .error(String(localized: "error.article_load_failed"))
        }
    }
}
