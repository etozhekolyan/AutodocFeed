//
//  NewsEndpoint.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Фабрики `Endpoint` для публичного API Autodoc.
/// Используем enum без кейсов как пространство имён для чистых функций —
/// инстанцировать его нельзя, что защищает от случайного `NewsEndpoint()`.
enum NewsEndpoint {
    /// Базовый URL боевого API. Force-unwrap безопасен: строка-литерал заведомо валидна.
    static let baseURL = URL(string: "https://webapi.autodoc.ru")!

    /// Эндпоинт получения страницы ленты: `/api/news/{page}/{pageSize}`.
    /// Возвращает `nil` при некорректных параметрах пагинации, чтобы не отправлять заведомо невалидный запрос.
    static func feed(page: Int, pageSize: Int) -> Endpoint? {
        guard page >= 1, pageSize >= 1 else { return nil }
        return Endpoint(
            baseURL: baseURL,
            path: ["api", "news", "\(page)", "\(pageSize)"]
        )
    }

    /// Эндпоинт получения полной статьи по её относительному `urlPath`.
    /// Путь приходит с бэкенда "как есть" и может содержать слэши,
    /// поэтому разбираем его на сегменты — так `Endpoint.url()` корректно их закодирует.
    static func article(urlPath: String) -> Endpoint? {
        let segments = urlPath
            .split(separator: "/", omittingEmptySubsequences: true)
            .map(String.init)
        guard !segments.isEmpty else { return nil }
        return Endpoint(
            baseURL: baseURL,
            path: ["api", "news", "item"] + segments
        )
    }
}
