//
//  AppDelegate.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit

/// Точка входа приложения на уровне `UIApplication`.
/// Отвечает за глобальную настройку процесса и конфигурацию сцен (UIScene).
@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    /// Вызывается один раз при старте процесса.
    /// Здесь настраивается общий `URLCache` с лимитами памяти/диска —
    /// этот кэш используется `URLSession.shared` для HTTP-уровня кэширования
    /// (в том числе `AsyncImageView` и загрузки изображений).
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 10 МБ в памяти и 50 МБ на диске — компромисс между отзывчивостью
        // и расходом места под кэш ответов и миниатюр.
        URLCache.shared = URLCache(
            memoryCapacity: 10 * 1024 * 1024,
            diskCapacity: 50 * 1024 * 1024,
            diskPath: "AutodocFeed.URLCache"
        )
        return true
    }

    /// Возвращает конфигурацию сцены при её создании.
    /// Имя `"Default Configuration"` должно совпадать с записью в `Info.plist`,
    /// иначе система не найдёт `SceneDelegate` и покажет пустое окно.
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }
}
