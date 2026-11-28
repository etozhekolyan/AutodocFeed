//
//  SceneDelegate.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit

/// Делегат UIScene — владеет окном конкретной сцены и запускает её корневой координатор.
/// На iPad возможно несколько параллельных сцен, поэтому у каждой свой `AppCoordinator`.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    /// Корневое окно сцены. Система требует именно свойство `window` для сцен с UIWindowScene.
    var window: UIWindow?

    // Удерживаем координатор сильной ссылкой на протяжении жизни сцены,
    // иначе он будет освобождён сразу после `scene(_:willConnectTo:...)`.
    private var coordinator: AppCoordinator?

    /// Точка создания UI сцены: создаём окно под переданный `UIWindowScene`
    /// и передаём управление корневому координатору.
    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        let coordinator = AppCoordinator(window: window, dependencies: .live())
        self.window = window
        self.coordinator = coordinator
        coordinator.start()
    }
}
