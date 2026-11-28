//
//  APIError.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 02.11.2026.
//

import Foundation

extension APIError {
    /// Текст ошибки для показа пользователю.
    /// Ключи берутся из string catalog'а — это даёт готовую локализацию и однообразные формулировки.
    /// Отсутствие интернета выделяется отдельным сообщением, т.к. требует иного действия от пользователя
    /// (включить сеть, а не "повторить попытку").
    var userMessage: String {
        switch self {
        case .badURL:
            return String(localized: "error.bad_url")
        case .transport(let urlError):
            if urlError.code == .notConnectedToInternet || urlError.code == .networkConnectionLost {
                return String(localized: "error.no_connection")
            }
            return String(localized: "error.network")
        case .http(let status):
            return String(format: String(localized: "error.http_status"), status)
        case .decoding:
            return String(localized: "error.decoding")
        case .cancelled:
            return String(localized: "error.cancelled")
        }
    }
}
