//
//  NewsListViewModel.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation
import Combine

/// Основные состояния экрана ленты.
/// `loaded` отражает валидный список (даже если потом идёт подгрузка следующей страницы),
/// `empty` — сервер ответил пустотой, `error` — не удалось получить первую страницу.
enum NewsListState: Equatable {
    case idle
    case loading
    case loaded
    case empty
    case error(String)
}

/// Протокол ViewModel списка новостей.
/// Опубликованные свойства выдаются как `AnyPublisher`, чтобы контроллер не зависел от `@Published`.
@MainActor
protocol NewsListViewModelProtocol: AnyObject {
    var statePublisher: AnyPublisher<NewsListState, Never> { get }
    var itemsPublisher: AnyPublisher<[NewsItem], Never> { get }
    var isLoadingMorePublisher: AnyPublisher<Bool, Never> { get }
    var isRefreshingPublisher: AnyPublisher<Bool, Never> { get }

    /// Текущий список элементов (синхронный доступ для dataSource).
    var items: [NewsItem] { get }
    /// Идёт ли подгрузка следующей страницы.
    var isLoadingMore: Bool { get }

    /// Первичная загрузка ленты (при появлении экрана).
    func loadInitial()
    /// Pull-to-refresh: перезапрашивает с первой страницы.
    func refresh()
    /// Сигнал от UI "ячейка №N показана" — триггер для подгрузки, когда пользователь близок к концу.
    func loadMoreIfNeeded(currentIndex: Int)
}

/// Основная реализация VM ленты.
///
/// Логика пагинации:
/// - `currentPage` — последняя успешно загруженная страница;
/// - `totalCount` — общее число материалов, присылается сервером (0 до первой удачной загрузки);
/// - `canLoadMore` разрешает подгрузку, пока не выбрали весь каталог;
/// - активная загрузка хранится в `loadTask`, чтобы при refresh/перезапуске её можно было отменить.
@MainActor
final class NewsListViewModel: NewsListViewModelProtocol {
    @Published private(set) var state: NewsListState = .idle
    @Published private(set) var items: [NewsItem] = []
    @Published private(set) var isLoadingMore: Bool = false
    @Published private(set) var isRefreshing: Bool = false

    var statePublisher: AnyPublisher<NewsListState, Never> { $state.eraseToAnyPublisher() }
    var itemsPublisher: AnyPublisher<[NewsItem], Never> { $items.eraseToAnyPublisher() }
    var isLoadingMorePublisher: AnyPublisher<Bool, Never> { $isLoadingMore.eraseToAnyPublisher() }
    var isRefreshingPublisher: AnyPublisher<Bool, Never> { $isRefreshing.eraseToAnyPublisher() }

    private let service: NewsServiceProtocol
    private let articleCache: ArticleCaching
    private let pageSize: Int

    // Номер последней успешно загруженной страницы (1-based). 0 означает, что ещё ничего не загружено.
    private var currentPage: Int = 0
    // Общее число материалов в ленте по версии сервера. Пока 0 — считаем, что подгружать можно.
    private var totalCount: Int = 0
    // Текущая активная задача загрузки. Хранится, чтобы отменить её при refresh или повторном вызове.
    private var loadTask: Task<Void, Never>?

    init(service: NewsServiceProtocol, articleCache: ArticleCaching, pageSize: Int = 15) {
        self.service = service
        self.articleCache = articleCache
        self.pageSize = pageSize
    }

    /// Можно ли запросить следующую страницу: либо ещё не знаем общий размер, либо он не выбран.
    var canLoadMore: Bool {
        totalCount == 0 || items.count < totalCount
    }

    func loadInitial() {
        guard state != .loading else { return }
        loadTask?.cancel()
        state = .loading
        currentPage = 0
        loadTask = Task { [weak self] in
            await self?.fetchNext(resetting: true)
        }
    }

    /// Pull-to-refresh: сбрасывает кэш статей (они могли устареть) и перезапрашивает первую страницу.
    func refresh() {
        guard !isRefreshing else { return }
        loadTask?.cancel()
        articleCache.removeAll()
        isRefreshing = true
        currentPage = 0
        loadTask = Task { [weak self] in
            await self?.fetchNext(resetting: true)
            self?.isRefreshing = false
        }
    }

    /// Если пользователь подъехал к последним 5 ячейкам — заранее запрашиваем следующую страницу.
    /// Так пагинация выглядит бесшовной: данные успевают приехать до того, как юзер упрётся в конец.
    func loadMoreIfNeeded(currentIndex: Int) {
        guard canLoadMore, !isLoadingMore, state == .loaded else { return }
        let threshold = max(0, items.count - 5)
        guard currentIndex >= threshold else { return }
        loadMore()
    }

    func loadMore() {
        guard canLoadMore, !isLoadingMore, state == .loaded else { return }
        isLoadingMore = true
        Task { [weak self] in
            await self?.fetchNext(resetting: false)
            self?.isLoadingMore = false
        }
    }

    /// Запрашивает следующую страницу.
    /// - Parameter resetting: `true` — полностью заменить `items` (первичная загрузка / refresh),
    ///   `false` — догрузить к существующим, фильтруя дубликаты по `id`.
    ///
    /// Логика ошибок: если упали при `resetting` и список пуст — показываем экран ошибки;
    /// если это была догрузка — молча возвращаемся в `.loaded`, список уже есть,
    /// нет смысла заменять его экраном ошибки.
    private func fetchNext(resetting: Bool) async {
        let page = currentPage + 1
        do {
            let response = try await service.fetchNews(page: page, pageSize: pageSize)
            if Task.isCancelled { return }
            currentPage = page
            totalCount = response.totalCount

            if resetting {
                items = response.news
            } else {
                // Бэкенд иногда возвращает дубликаты между страницами при перестройке индекса —
                // отфильтровываем, чтобы diffable data source не упал на одинаковых id.
                let existing = Set(items.map(\.id))
                items.append(contentsOf: response.news.filter { !existing.contains($0.id) })
            }

            if items.isEmpty {
                state = .empty
            } else {
                state = .loaded
            }
        } catch is CancellationError {
            return
        } catch let apiError as APIError where apiError == .cancelled {
            return
        } catch let apiError as APIError {
            if resetting && items.isEmpty {
                state = .error(apiError.userMessage)
            } else {
                state = .loaded
            }
        } catch {
            if resetting && items.isEmpty {
                state = .error(String(localized: "error.unknown"))
            } else {
                state = .loaded
            }
        }
    }
}
