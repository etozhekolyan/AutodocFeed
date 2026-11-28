//
//  NewsDateDecoding.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 02.11.2026.
//

import Foundation

/// Стратегия декодирования дат из API Autodoc.
///
/// Бэкенд присылает даты в нескольких несовместимых форматах — без TZ ("2024-01-02T15:04:05"),
/// с миллисекундами, или полноценный ISO-8601 с суффиксом зоны. Пробегаемся по форматтерам
/// последовательно от самого частого к редкому; "наивные" (без TZ) трактуем как UTC.
nonisolated enum NewsDateDecoding {
    /// Кастомная стратегия для `JSONDecoder.dateDecodingStrategy`.
    static let strategy: JSONDecoder.DateDecodingStrategy = .custom { decoder in
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        if let date = naive.date(from: raw) { return date }
        if let date = naiveFractional.date(from: raw) { return date }
        if let date = iso.date(from: raw) { return date }
        if let date = isoFractional.date(from: raw) { return date }
        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Unsupported date format: \(raw)"
        )
    }

    // Форматтеры — тяжёлые объекты; создаём их один раз и переиспользуем.
    // Locale "en_US_POSIX" обязателен для парсинга фиксированных форматов
    // независимо от региональных настроек устройства.

    /// Без TZ: `yyyy-MM-dd'T'HH:mm:ss`. Трактуется как UTC.
    private static let naive: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter
    }()

    /// Без TZ, с миллисекундами: `yyyy-MM-dd'T'HH:mm:ss.SSS`.
    private static let naiveFractional: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS"
        return formatter
    }()

    /// Полноценный ISO-8601 с явной TZ.
    private static let iso: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    /// ISO-8601 с дробной частью секунд.
    private static let isoFractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
}

nonisolated extension JSONDecoder {
    /// Готовый декодер для моделей новостей — с подключённой `NewsDateDecoding.strategy`.
    /// Используем `var` вместо `let`, чтобы в тестах и разных местах всегда получать свежий экземпляр
    /// (JSONDecoder не является потокобезопасным при записи настроек).
    static var newsDecoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = NewsDateDecoding.strategy
        return decoder
    }
}
