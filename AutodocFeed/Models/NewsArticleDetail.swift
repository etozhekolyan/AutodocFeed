//
//  NewsArticleDetail.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Полная модель статьи, которую возвращает эндпоинт `/api/news/item/...`.
/// В отличие от `NewsItem`, содержит поле `text` с основным HTML-телом материала.
struct NewsArticleDetail: Decodable, Sendable, Identifiable {
    let id: Int
    let title: String
    let description: String
    /// Основной текст статьи в HTML — рендерится через `HTMLRenderer`.
    let text: String
    let publishedDate: Date
    /// Относительный путь статьи на сайте Autodoc (используется для построения эндпоинта детали).
    let url: String
    /// Полный URL для открытия в браузере / шаринга.
    let fullUrl: URL
    /// Главное изображение статьи. `nil`, если у материала нет обложки.
    let titleImageUrl: URL?
    let categoryType: String
}
