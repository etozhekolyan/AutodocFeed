//
//  ImageLoader.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 05.11.2026.
//

import UIKit

/// Загрузчик картинок поверх `ImageCaching` с дедупликацией параллельных запросов.
@MainActor
protocol ImageLoading: AnyObject {
    /// Возвращает картинку: из кэша, из текущего inflight-запроса или по сети.
    func image(for url: URL) async throws -> UIImage
    /// Префетч: запускает подгрузку в фоне без ожидания результата.
    func prefetch(_ urls: [URL])
}

/// Реализация `ImageLoading`.
///
/// Ключевое поведение — "inflight dictionary": если ту же картинку уже тянут,
/// новые запросы разделяют один `Task`, а не плодят параллельные сетевые вызовы
/// (критично при быстром скролле, когда ячейки просят одну и ту же картинку).
@MainActor
final class ImageLoader: ImageLoading {
    private let session: URLSession
    private let cache: ImageCaching

    // URL → Task. Дедупликация загрузок для одной и той же картинки.
    // Доступ сериализован MainActor-ом, поэтому обычный Dictionary безопасен.
    private var inflight: [URL: Task<UIImage, Error>] = [:]

    init(session: URLSession = .shared, cache: ImageCaching) {
        self.session = session
        self.cache = cache
    }

    func image(for url: URL) async throws -> UIImage {
        if let cached = await cache.image(for: url) {
            return cached
        }
        // Уже идёт загрузка этой картинки — подписываемся на её результат.
        if let existing = inflight[url] {
            return try await existing.value
        }
        let task = Task<UIImage, Error> { [session, cache] in
            let (data, response) = try await session.data(from: url)
            try Task.checkCancellation()
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw APIError.http(status: http.statusCode)
            }
            guard let image = UIImage(data: data) else {
                throw APIError.decoding
            }
            await cache.store(image, data: data, for: url)
            return image
        }
        inflight[url] = task
        // Удаляем из таблицы и при успехе, и при ошибке — чтобы потом можно было повторить.
        defer { inflight[url] = nil }
        do {
            return try await task.value
        } catch is CancellationError {
            // Приводим к единому `APIError.cancelled` для верхних слоёв.
            throw APIError.cancelled
        }
    }

    /// Fire-and-forget загрузка списка URL — удобно для prefetch в UICollectionView.
    /// Пропускаем URL, уже имеющие inflight-задачу, чтобы не дублировать работу.
    func prefetch(_ urls: [URL]) {
        for url in urls where inflight[url] == nil {
            Task { [weak self] in
                _ = try? await self?.image(for: url)
            }
        }
    }
}
