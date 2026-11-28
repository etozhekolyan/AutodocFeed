//
//  NewsService.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Доменный сервис получения данных о новостях.
/// Скрывает за собой и построение `Endpoint`, и сам HTTP-клиент.
protocol NewsServiceProtocol: Sendable {
    /// Получает одну страницу ленты.
    func fetchNews(page: Int, pageSize: Int) async throws -> NewsResponse
    /// Получает подробности одной статьи по её `urlPath` из превью.
    func fetchArticle(urlPath: String) async throws -> NewsArticleDetail
}

/// Боевая реализация `NewsServiceProtocol`.
/// `nonisolated` — не завязана на `MainActor`, безопасно вызывать из фоновых тасков.
nonisolated final class NewsService: NewsServiceProtocol {
    private let client: HTTPClient
    private let decoder: JSONDecoder

    init(client: HTTPClient, decoder: JSONDecoder = .newsDecoder) {
        self.client = client
        self.decoder = decoder
    }

    func fetchNews(page: Int, pageSize: Int) async throws -> NewsResponse {
        guard let endpoint = NewsEndpoint.feed(page: page, pageSize: pageSize) else {
            throw APIError.badURL
        }
        return try await client.send(endpoint, decoder: decoder)
    }

    func fetchArticle(urlPath: String) async throws -> NewsArticleDetail {
        guard let endpoint = NewsEndpoint.article(urlPath: urlPath) else {
            throw APIError.badURL
        }
        return try await client.send(endpoint, decoder: decoder)
    }
}
