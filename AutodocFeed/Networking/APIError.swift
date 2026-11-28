//
//  APIError.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import Foundation

/// Ошибки сетевого слоя приложения.
/// Приводятся к единому типу на границе `HTTPClient`, чтобы верхние уровни
/// (сервисы, VM, UI) оперировали доменной семантикой, а не `URLError`/`DecodingError`.
enum APIError: Error, Equatable, Sendable {
    /// Не удалось собрать корректный `URL` из `Endpoint` (например, пустой path).
    case badURL
    /// Проблема транспортного уровня: нет сети, таймаут, DNS и т. п.
    case transport(URLError)
    /// HTTP-ответ пришёл, но статус вне диапазона 2xx.
    case http(status: Int)
    /// Тело ответа не удалось декодировать в ожидаемую модель.
    case decoding
    /// Задача была отменена (например, ушли с экрана до завершения запроса).
    case cancelled
}
