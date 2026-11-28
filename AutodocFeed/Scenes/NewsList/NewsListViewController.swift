//
//  NewsListViewController.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit
import Combine

/// Обратная связь контроллера списка внешнему координатору о тапе по новости.
protocol NewsListViewControllerDelegate: AnyObject {
    func newsList(_ controller: NewsListViewController, didSelect item: NewsItem)
}

/// Секции diffable data source — у списка она одна.
/// `nonisolated` + `Sendable`, т. к. snapshot'ы могут строиться вне main actor-а.
nonisolated enum NewsListSection: Hashable, Sendable { case main }

/// Экран ленты новостей.
/// Связывает Combine-ViewModel с `UICollectionViewDiffableDataSource`
/// и отрисовывает три верхних состояния: загрузка / контент / ошибка (или пусто).
final class NewsListViewController: UIViewController {

    private let viewModel: NewsListViewModelProtocol
    private let imageLoader: ImageLoading
    private var cancellables = Set<AnyCancellable>()

    weak var delegate: NewsListViewControllerDelegate?

    private lazy var collectionView: UICollectionView = {
        let view = UICollectionView(frame: .zero, collectionViewLayout: NewsListLayout.make())
        view.backgroundColor = .systemBackground
        view.alwaysBounceVertical = true
        view.contentInsetAdjustmentBehavior = .automatic
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let refreshControl = UIRefreshControl()
    private let loadingView = LoadingOverlayView()
    private let messageView = MessageOverlayView()

    private lazy var dataSource = makeDataSource()
    // Ссылка на сейчас видимый футер — чтобы обновлять спиннер, не пересобирая snapshot.
    private weak var pagingFooter: PagingFooterView?

    init(viewModel: NewsListViewModelProtocol, imageLoader: ImageLoading) {
        self.viewModel = viewModel
        self.imageLoader = imageLoader
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "news_list.title")
        navigationItem.largeTitleDisplayMode = .always
        view.backgroundColor = .systemBackground
        setupCollectionView()
        setupOverlays()
        bindViewModel()
        viewModel.loadInitial()
    }

    private func setupCollectionView() {
        view.addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: view.topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])

        collectionView.register(NewsCell.self, forCellWithReuseIdentifier: NewsCell.reuseIdentifier)
        collectionView.register(
            PagingFooterView.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionFooter,
            withReuseIdentifier: PagingFooterView.reuseIdentifier
        )
        collectionView.delegate = self
        collectionView.prefetchDataSource = self
        collectionView.dataSource = dataSource

        refreshControl.addAction(UIAction { [weak self] _ in
            self?.viewModel.refresh()
        }, for: .valueChanged)
        collectionView.refreshControl = refreshControl
    }

    private func setupOverlays() {
        [loadingView, messageView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview($0)
            NSLayoutConstraint.activate([
                $0.topAnchor.constraint(equalTo: view.topAnchor),
                $0.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                $0.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                $0.trailingAnchor.constraint(equalTo: view.trailingAnchor)
            ])
            $0.isHidden = true
        }
    }

    /// Собирает diffable data source. В snapshot кладём только `NewsItem.ID`,
    /// а сам `NewsItem` достаём из VM — так diff'ы работают стабильно даже при обновлении полей.
    private func makeDataSource() -> UICollectionViewDiffableDataSource<NewsListSection, NewsItem.ID> {
        let dataSource = UICollectionViewDiffableDataSource<NewsListSection, NewsItem.ID>(
            collectionView: collectionView
        ) { [weak self] collectionView, indexPath, itemID in
            guard let self,
                  let cell = collectionView.dequeueReusableCell(
                    withReuseIdentifier: NewsCell.reuseIdentifier,
                    for: indexPath
                  ) as? NewsCell,
                  let item = self.viewModel.items.first(where: { $0.id == itemID })
            else { return UICollectionViewCell() }
            cell.configure(with: item, imageLoader: self.imageLoader)
            return cell
        }

        dataSource.supplementaryViewProvider = { [weak self] collectionView, kind, indexPath in
            guard kind == UICollectionView.elementKindSectionFooter else { return nil }
            let footer = collectionView.dequeueReusableSupplementaryView(
                ofKind: kind,
                withReuseIdentifier: PagingFooterView.reuseIdentifier,
                for: indexPath
            ) as? PagingFooterView
            footer?.setLoading(self?.viewModel.isLoadingMore ?? false)
            self?.pagingFooter = footer
            return footer
        }

        return dataSource
    }

    private func bindViewModel() {
        viewModel.itemsPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] items in
                self?.applySnapshot(items: items)
            }
            .store(in: &cancellables)

        viewModel.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.render(state: state)
            }
            .store(in: &cancellables)

        viewModel.isLoadingMorePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] loading in
                self?.pagingFooter?.setLoading(loading)
            }
            .store(in: &cancellables)

        viewModel.isRefreshingPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] refreshing in
                if !refreshing {
                    self?.refreshControl.endRefreshing()
                }
            }
            .store(in: &cancellables)
    }

    /// Возвращает source-view для zoom-перехода на деталь по id новости.
    /// Используется координатором как замыкание — на момент вызова ячейка может быть уже утилизирована,
    /// поэтому результат может быть `nil`.
    func zoomSourceView(for itemID: NewsItem.ID) -> UIView? {
        guard let indexPath = dataSource.indexPath(for: itemID),
              let cell = collectionView.cellForItem(at: indexPath) as? NewsCell
        else { return nil }
        return cell.zoomSourceView
    }

    private func applySnapshot(items: [NewsItem]) {
        var snapshot = NSDiffableDataSourceSnapshot<NewsListSection, NewsItem.ID>()
        snapshot.appendSections([NewsListSection.main])
        snapshot.appendItems(items.map(\.id), toSection: NewsListSection.main)
        dataSource.apply(snapshot, animatingDifferences: true)
    }

    private func render(state: NewsListState) {
        switch state {
        case .idle:
            loadingView.isHidden = true
            messageView.isHidden = true
        case .loading:
            loadingView.isHidden = false
            messageView.isHidden = true
        case .loaded:
            loadingView.isHidden = true
            messageView.isHidden = true
        case .empty:
            loadingView.isHidden = true
            messageView.configureEmpty()
            messageView.isHidden = false
        case .error(let message):
            loadingView.isHidden = true
            messageView.configureError(message) { [weak self] in
                self?.viewModel.loadInitial()
            }
            messageView.isHidden = false
        }
    }
}

// MARK: - UICollectionViewDelegate

extension NewsListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        // Доп. защита от рассинхрона между snapshot и items (например, после refresh).
        guard viewModel.items.indices.contains(indexPath.item) else { return }
        let item = viewModel.items[indexPath.item]
        delegate?.newsList(self, didSelect: item)
    }

    /// Триггер подгрузки следующей страницы по мере скролла.
    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        viewModel.loadMoreIfNeeded(currentIndex: indexPath.item)
    }
}

// MARK: - UICollectionViewDataSourcePrefetching

extension NewsListViewController: UICollectionViewDataSourcePrefetching {
    /// Префетч миниатюр для ячеек, которые скоро окажутся на экране.
    /// `ImageLoader.prefetch` сам дедуплицирует запросы, поэтому можно вызывать свободно.
    func collectionView(_ collectionView: UICollectionView, prefetchItemsAt indexPaths: [IndexPath]) {
        let urls = indexPaths
            .compactMap { viewModel.items.indices.contains($0.item) ? viewModel.items[$0.item] : nil }
            .map(\.titleImageUrl)
            .compactMap { $0 }
        imageLoader.prefetch(urls)
    }
}
