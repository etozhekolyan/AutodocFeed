//
//  NewsResponse.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Ответ API на запрос страницы ленты.
struct NewsResponse: Decodable, Sendable {
    /// Массив новостей текущей страницы.
    let news: [NewsItem]
    /// Общее число материалов в ленте — используется для определения,
    /// нужна ли подгрузка следующей страницы.
    let totalCount: Int
}
