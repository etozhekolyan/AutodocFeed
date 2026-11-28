//
//  HTMLRenderer.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 05.11.2026.
//

import UIKit

/// Конвертация HTML-текста статьи в `NSAttributedString`.
///
/// Используем нативный HTML-импорт `NSAttributedString`, но дополнительно:
/// - оборачиваем HTML в `<style>` с системным шрифтом и корректным интервалом,
/// - прогоняем результат через `postProcess`, чтобы заменить встроенные шрифты
///   на системные с поддержкой Dynamic Type и нормальным цветом текста.
///
/// Важно, что HTML-рендер `NSAttributedString` требует main thread — отсюда `@MainActor`.
@MainActor
enum HTMLRenderer {
    /// Преобразует HTML в attributed-строку, готовую для `UILabel`/`UITextView`.
    /// При любой ошибке парсинга фолбэчит на plain-текст без тегов,
    /// чтобы пользователь увидел хотя бы контент, а не пустой экран.
    static func attributedString(fromHTML html: String) -> NSAttributedString {
        let wrapped = Self.wrap(html)
        guard let data = wrapped.data(using: .utf8) else {
            return NSAttributedString(string: Self.stripTags(html))
        }

        let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
            .documentType: NSAttributedString.DocumentType.html,
            .characterEncoding: String.Encoding.utf8.rawValue
        ]

        guard let raw = try? NSAttributedString(data: data, options: options, documentAttributes: nil) else {
            return NSAttributedString(string: Self.stripTags(html))
        }

        return Self.postProcess(raw)
    }

    /// Добавляет минимальный CSS: системный шрифт, расстояние между параграфами,
    /// подчёркивание ссылок и скрытие картинок (они показываются отдельным UIImageView).
    private static func wrap(_ html: String) -> String {
        """
        <style>
            body { font-family: -apple-system; font-size: 17px; line-height: 1.5; }
            p { margin: 0 0 12px 0; }
            a { text-decoration: underline; }
            img { display: none; }
        </style>
        \(html)
        """
    }

    /// Доводит результат HTML-импорта до состояния, пригодного для UI:
    /// 1) заменяет шрифт WebKit на системный (сохраняя bold/italic) и масштабирует его под Dynamic Type;
    /// 2) приводит цвет обычного текста к `.label` (HTML обычно задаёт чёрный, что ломает dark mode),
    ///    ссылки оставляет с их цветом;
    /// 3) удаляет хвостовые переводы строк, которые WebKit любит добавлять в конец.
    private static func postProcess(_ attributed: NSAttributedString) -> NSAttributedString {
        let mutable = NSMutableAttributedString(attributedString: attributed)
        let fullRange = NSRange(location: 0, length: mutable.length)

        let bodyMetrics = UIFontMetrics(forTextStyle: .body)
        mutable.enumerateAttribute(.font, in: fullRange, options: []) { value, range, _ in
            guard let font = value as? UIFont else { return }
            let descriptor = Self.systemDescriptor(from: font)
            let base = UIFont(descriptor: descriptor, size: 17)
            let scaled = bodyMetrics.scaledFont(for: base)
            mutable.addAttribute(.font, value: scaled, range: range)
        }

        mutable.enumerateAttribute(.link, in: fullRange, options: []) { value, range, _ in
            if value == nil {
                mutable.removeAttribute(.foregroundColor, range: range)
                mutable.addAttribute(.foregroundColor, value: UIColor.label, range: range)
            }
        }

        while mutable.length > 0,
              let last = mutable.string.last,
              last.isNewline || last.isWhitespace {
            mutable.deleteCharacters(in: NSRange(location: mutable.length - 1, length: 1))
        }

        return mutable
    }

    /// Строит системный `UIFontDescriptor`, сохраняя жирность/курсив исходного шрифта.
    /// Используется для подмены WebKit-шрифта (например, "Times") на `UIFont.systemFont`.
    private static func systemDescriptor(from font: UIFont) -> UIFontDescriptor {
        var traits: UIFontDescriptor.SymbolicTraits = []
        if font.fontDescriptor.symbolicTraits.contains(.traitBold) { traits.insert(.traitBold) }
        if font.fontDescriptor.symbolicTraits.contains(.traitItalic) { traits.insert(.traitItalic) }

        let base = UIFont.systemFont(ofSize: 17)
        if traits.isEmpty { return base.fontDescriptor }
        return base.fontDescriptor.withSymbolicTraits(traits) ?? base.fontDescriptor
    }

    /// Аварийный фолбэк: удаляет все теги через regex и декодирует `&nbsp;`.
    /// Используется, когда нативный HTML-рендер не смог прочитать входные данные.
    private static func stripTags(_ html: String) -> String {
        html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
