//
//  HTTPClient.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Абстракция над HTTP-уровнем.
/// Протокол позволяет подменять реализацию в тестах (`MockHTTPClient`)
/// и держит клиентский код независимым от `URLSession`.
protocol HTTPClient: Sendable {
    /// Отправляет запрос и декодирует ответ в тип `T`.
    /// На выходе всегда `APIError` (не `URLError`/`DecodingError`) — см. `APIError`.
    func send<T: Decodable>(_ endpoint: Endpoint, decoder: JSONDecoder) async throws -> T
}

/// Реализация `HTTPClient` поверх `URLSession`.
/// `nonisolated`, т.к. весь ввод/вывод стейтлес и безопасен из любого контекста.
nonisolated final class URLSessionHTTPClient: HTTPClient {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func send<T: Decodable>(_ endpoint: Endpoint, decoder: JSONDecoder) async throws -> T {
        guard let url = endpoint.url() else {
            throw APIError.badURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        // Используем протокольный кэш — он уважает заголовки `Cache-Control` ответа,
        // что вместе с `URLCache.shared` из `AppDelegate` даёт прозрачное HTTP-кэширование.
        request.cachePolicy = .useProtocolCachePolicy
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        for (field, value) in endpoint.headers {
            request.setValue(value, forHTTPHeaderField: field)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let urlError as URLError where urlError.code == .cancelled {
            // Отмена — ожидаемый сценарий (пользователь ушёл с экрана),
            // отличаем её от настоящих транспортных ошибок, чтобы UI не показывал ошибку.
            throw APIError.cancelled
        } catch let urlError as URLError {
            throw APIError.transport(urlError)
        }

        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw APIError.http(status: http.statusCode)
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decoding
        }
    }
}
