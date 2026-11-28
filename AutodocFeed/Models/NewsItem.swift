//
//  NewsItem.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Превью новости в ленте — то, что показывается в ячейке списка.
/// Для открытия полного материала по этому превью запрашивается `NewsArticleDetail`.
/// Соответствие `Hashable` требуется для `UICollectionViewDiffableDataSource`.
struct NewsItem: Decodable, Hashable, Sendable, Identifiable {
    let id: Int
    let title: String
    let description: String
    let publishedDate: Date
    /// Относительный путь — ключ для запроса деталей статьи.
    let url: String
    let fullUrl: URL
    /// Миниатюра для карточки. `nil`, если у новости нет картинки.
    let titleImageUrl: URL?
    let categoryType: String
}
