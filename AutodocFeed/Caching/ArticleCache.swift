//
//  ArticleCache.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 05.11.2026.
//

import UIKit

/// Кэш уже отрендеренных HTML-статей в виде `NSAttributedString`.
/// `HTMLRenderer` отрисовка — дорогая операция (~десятки мс для большой статьи),
/// поэтому результат переиспользуется при возврате на уже открытый материал.
@MainActor
protocol ArticleCaching: AnyObject {
    /// Возвращает закэшированную отрисовку статьи или `nil`.
    func attributedString(for key: String) -> NSAttributedString?
    /// Кладёт отрисовку в кэш под заданным ключом (обычно — `urlPath` статьи).
    func store(_ value: NSAttributedString, for key: String)
    /// Полная очистка кэша (например, при изменении Dynamic Type).
    func removeAll()
}

/// Реализация `ArticleCaching` только в памяти — на диск не пишем,
/// т. к. макет и шрифт могут поменяться между запусками (Dynamic Type, тема).
@MainActor
final class ArticleCache: ArticleCaching {
    private let memory: NSCache<NSString, NSAttributedString>
    private var contentSizeObserver: NSObjectProtocol?

    init(countLimit: Int = 50) {
        let cache = NSCache<NSString, NSAttributedString>()
        cache.countLimit = countLimit
        self.memory = cache

        // При смене размера системного шрифта (Dynamic Type) все отрисовки устаревают —
        // сбрасываем кэш целиком, чтобы статьи перерендерились под новый размер.
        contentSizeObserver = NotificationCenter.default.addObserver(
            forName: UIContentSizeCategory.didChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // Колбэк приходит на main queue, но компилятор не знает об этом —
            // `assumeIsolated` явно сообщает о MainActor-контексте.
            MainActor.assumeIsolated { self?.memory.removeAllObjects() }
        }
    }

    deinit {
        if let contentSizeObserver {
            NotificationCenter.default.removeObserver(contentSizeObserver)
        }
    }

    func attributedString(for key: String) -> NSAttributedString? {
        memory.object(forKey: key as NSString)
    }

    func store(_ value: NSAttributedString, for key: String) {
        memory.setObject(value, forKey: key as NSString)
    }

    func removeAll() {
        memory.removeAllObjects()
    }
}
