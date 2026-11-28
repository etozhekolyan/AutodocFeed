//
//  AppCoordinator.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit

/// Корневой координатор сцены.
/// Собирает `UISplitViewController` со списком новостей (primary) и экраном деталей (secondary),
/// а также обрабатывает выбор новости — на компактной ширине делает `push`,
/// на regular — заменяет вторичную колонку.
@MainActor
final class AppCoordinator: NSObject, Coordinator {
    private let window: UIWindow
    private let dependencies: AppDependencies

    // weak: контроллеры удерживаются иерархией UIKit (окно → split → nav → VC).
    // Храним только чтобы оперативно показывать деталь в secondary.
    private weak var splitViewController: UISplitViewController?
    private weak var listViewController: NewsListViewController?

    init(window: UIWindow, dependencies: AppDependencies) {
        self.window = window
        self.dependencies = dependencies
    }

    /// Собирает иерархию split-view и назначает её корневым контроллером окна.
    func start() {
        let viewModel = NewsListViewModel(
            service: dependencies.newsService,
            articleCache: dependencies.articleCache
        )
        let listVC = NewsListViewController(viewModel: viewModel, imageLoader: dependencies.imageLoader)
        listVC.delegate = self
        self.listViewController = listVC

        let primaryNav = UINavigationController(rootViewController: listVC)
        primaryNav.navigationBar.prefersLargeTitles = true

        // Плейсхолдер во вторичной колонке — пока пользователь ничего не выбрал на iPad.
        let placeholderNav = UINavigationController(rootViewController: PlaceholderDetailViewController())

        let split = UISplitViewController(style: .doubleColumn)
        split.setViewController(primaryNav, for: .primary)
        split.setViewController(placeholderNav, for: .secondary)
        split.preferredDisplayMode = .oneBesideSecondary
        split.preferredSplitBehavior = .tile
        split.showsSecondaryOnlyButton = true
        split.delegate = self
        self.splitViewController = split

        window.rootViewController = split
        window.makeKeyAndVisible()
    }
}

// MARK: - NewsListViewControllerDelegate

extension AppCoordinator: NewsListViewControllerDelegate {
    /// Обработчик выбора новости из списка.
    /// Поведение зависит от размера экрана:
    /// - regular (iPad / landscape): заменяем secondary-колонку, оставляя список видимым;
    /// - compact (iPhone portrait): push в текущую навигацию с zoom-анимацией от ячейки.
    func newsList(_ controller: NewsListViewController, didSelect item: NewsItem) {
        let detailViewModel = NewsDetailViewModel(
            preview: item,
            service: dependencies.newsService,
            cache: dependencies.articleCache
        )
        let detail = NewsDetailViewController(viewModel: detailViewModel, imageLoader: dependencies.imageLoader)
        let nav = UINavigationController(rootViewController: detail)

        if let split = splitViewController, split.traitCollection.horizontalSizeClass == .regular {
            split.setViewController(nav, for: .secondary)
            split.show(.secondary)
        } else {
            // Zoom-переход "растущий из ячейки" — iOS 18+ API.
            // Замыкание вызывается системой непосредственно перед анимацией,
            // поэтому берём контроллер через weak, чтобы не продлевать его жизнь.
            detail.preferredTransition = .zoom { [weak controller] _ in
                controller?.zoomSourceView(for: item.id)
            }
            controller.navigationController?.pushViewController(detail, animated: true)
        }
    }
}

// MARK: - UISplitViewControllerDelegate

extension AppCoordinator: UISplitViewControllerDelegate {
    /// При схлопывании split'а в один столбец (compact-width) показываем список, а не деталь.
    func splitViewController(
        _ svc: UISplitViewController,
        topColumnForCollapsingToProposedTopColumn proposedTopColumn: UISplitViewController.Column
    ) -> UISplitViewController.Column {
        .primary
    }
}
