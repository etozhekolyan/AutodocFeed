//
//  Endpoint.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Декларативное описание HTTP-запроса — декларирует "что" спросить, а не "как".
/// Конвертируется в `URL`/`URLRequest` внутри `HTTPClient`.
struct Endpoint: Sendable {
    /// HTTP-методы, поддерживаемые приложением.
    enum Method: String, Sendable {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case delete = "DELETE"
    }

    let baseURL: URL
    /// Сегменты пути — каждый добавляется через `appendingPathComponent`,
    /// что корректно экранирует спецсимволы в отличие от склейки строк.
    let path: [String]
    let method: Method
    let queryItems: [URLQueryItem]
    let headers: [String: String]

    init(
        baseURL: URL,
        path: [String],
        method: Method = .get,
        queryItems: [URLQueryItem] = [],
        headers: [String: String] = [:]
    ) {
        self.baseURL = baseURL
        self.path = path
        self.method = method
        self.queryItems = queryItems
        self.headers = headers
    }

    /// Собирает финальный `URL` из `baseURL`, пути и query-параметров.
    /// Возвращает `nil`, если `URLComponents` не смог сгенерировать результат
    /// (например, из-за некорректных символов в query-items).
    func url() -> URL? {
        var url = baseURL
        for segment in path {
            url = url.appendingPathComponent(segment)
        }
        guard !queryItems.isEmpty else { return url }
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = queryItems
        return components?.url
    }
}
