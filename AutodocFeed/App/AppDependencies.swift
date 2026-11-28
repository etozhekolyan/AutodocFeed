//
//  AppDependencies.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Контейнер зависимостей уровня приложения.
/// Собирается один раз в `SceneDelegate` и передаётся вниз координаторам/VM —
/// упрощает подмену реализаций в тестах и превью (DI через конструктор, без синглтонов).
@MainActor
struct AppDependencies {
    /// Низкоуровневый HTTP-клиент, абстрагирующий `URLSession`.
    let httpClient: HTTPClient
    /// Сервис для получения ленты новостей и статей.
    let newsService: NewsServiceProtocol
    /// Потокобезопасный кэш декодированных `UIImage` (двухуровневый).
    let imageCache: ImageCaching
    /// Загрузчик изображений по URL с дедупликацией параллельных запросов.
    let imageLoader: ImageLoading
    /// Кэш полных текстов статей — чтобы не запрашивать детальный ответ повторно.
    let articleCache: ArticleCaching

    /// Боевая конфигурация зависимостей для запуска в приложении.
    /// В тестах вместо этого собирается `AppDependencies` вручную с моками.
    static func live() -> AppDependencies {
        let http = URLSessionHTTPClient()
        let cache = ImageCache()
        let loader = ImageLoader(session: .shared, cache: cache)
        return AppDependencies(
            httpClient: http,
            newsService: NewsService(client: http),
            imageCache: cache,
            imageLoader: loader,
            articleCache: ArticleCache()
        )
    }
}
