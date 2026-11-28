//
//  ImageCache.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 05.11.2026.
//

import UIKit
import CryptoKit

/// Двухуровневый кэш декодированных изображений.
/// Уровни: `NSCache` в памяти (быстрый) + файлы в Caches-директории (переживает рестарт).
protocol ImageCaching: Sendable {
    /// Возвращает изображение, если оно есть в памяти/на диске; иначе `nil`.
    func image(for url: URL) async -> UIImage?
    /// Сохраняет распакованное изображение и исходные байты.
    /// Байты кладутся на диск, а `UIImage` — в память (минуем повторную декомпрессию).
    func store(_ image: UIImage, data: Data, for url: URL) async
    /// Сбрасывает и память, и файловый кэш.
    func removeAll() async
}

/// Актор-реализация `ImageCaching` — сериализует доступ к хранилищам.
///
/// `NSCache` и `FileManager` потокобезопасны сами по себе, поэтому помечены как
/// `nonisolated(unsafe)` — актор нужен нам только для упорядочивания операций над общим состоянием,
/// а не для защиты этих типов.
actor ImageCache: ImageCaching {
    private nonisolated(unsafe) let memory: NSCache<NSString, UIImage>
    private nonisolated(unsafe) let fileManager: FileManager
    private let diskDirectory: URL

    init(
        fileManager: FileManager = .default,
        countLimit: Int = 200,
        totalCostLimit: Int = 50 * 1024 * 1024,
        directoryName: String = "ImageCache"
    ) {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = countLimit
        // Лимит в байтах учитывает размер исходных данных картинок (параметр `cost`),
        // а не декодированное представление в памяти — достаточно грубой оценки.
        cache.totalCostLimit = totalCostLimit
        self.memory = cache
        self.fileManager = fileManager

        // Каталог Caches очищается системой при нехватке места — для кэша это корректное поведение.
        let caches = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        self.diskDirectory = caches.appendingPathComponent(directoryName, isDirectory: true)

        try? fileManager.createDirectory(at: diskDirectory, withIntermediateDirectories: true)
    }

    /// Lookup: сначала память, затем диск. При попадании с диска — поднимаем картинку в память.
    func image(for url: URL) -> UIImage? {
        let key = Self.key(for: url)
        if let cached = memory.object(forKey: key as NSString) {
            return cached
        }
        let fileURL = diskDirectory.appendingPathComponent(key)
        guard let data = try? Data(contentsOf: fileURL),
              let image = UIImage(data: data) else {
            return nil
        }
        memory.setObject(image, forKey: key as NSString, cost: data.count)
        return image
    }

    func store(_ image: UIImage, data: Data, for url: URL) {
        let key = Self.key(for: url)
        memory.setObject(image, forKey: key as NSString, cost: data.count)
        let fileURL = diskDirectory.appendingPathComponent(key)
        // `.atomic` гарантирует, что мы либо увидим полный файл, либо не увидим никакого —
        // критично для одновременной записи и чтения.
        try? data.write(to: fileURL, options: .atomic)
    }

    func removeAll() {
        memory.removeAllObjects()
        // Сносим каталог целиком и воссоздаём пустой — быстрее, чем пробегать по файлам.
        try? fileManager.removeItem(at: diskDirectory)
        try? fileManager.createDirectory(at: diskDirectory, withIntermediateDirectories: true)
    }

    /// SHA-256 от URL в hex — безопасное имя файла и равномерное распределение.
    /// Nonisolated, чтобы можно было считать ключ вне актора (например, в тестах).
    nonisolated static func key(for url: URL) -> String {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
