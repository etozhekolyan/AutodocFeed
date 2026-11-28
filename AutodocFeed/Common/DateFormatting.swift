//
//  DateFormatting.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 04.11.2026.
//

import Foundation

/// Общие форматтеры даты для отображения.
/// `DateFormatter` — тяжёлый тип (миллисекунды на инициализацию),
/// поэтому инстансы кэшируются в статических свойствах.
enum DateFormatting {
    /// Длинный формат даты без времени, напр. "15 ноября 2026 г.".
    static let display: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        return formatter
    }()

    /// Длинный формат даты с коротким временем, напр. "15 ноября 2026 г., 14:30".
    static let detailed: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter
    }()

    /// Короткий вариант без времени — для карточек в ленте.
    static func short(_ date: Date) -> String { display.string(from: date) }
    /// Полный вариант с временем — для экрана деталей.
    static func long(_ date: Date) -> String { detailed.string(from: date) }
}
