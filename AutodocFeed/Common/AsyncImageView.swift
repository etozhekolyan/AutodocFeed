//
//  AsyncImageView.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 04.11.2026.
//

import UIKit

/// `UIImageView`, умеющий асинхронно подгружать картинку по URL.
/// Решает классическую проблему ячеек с переиспользованием:
/// при повторной установке отменяет предыдущую загрузку и игнорирует её результат,
/// если URL за время запроса успел измениться.
final class AsyncImageView: UIImageView {
    // URL картинки, которую СЕЙЧАС должна показывать view.
    // По нему же сверяется актуальность асинхронного результата.
    private var currentURL: URL?

    // Активная задача загрузки. Отменяется при `cancel()` / `setImage()`.
    private var task: Task<Void, Never>?

    private let activityIndicator = UIActivityIndicatorView(style: .medium)

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    convenience init() { self.init(frame: .zero) }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        contentMode = .scaleAspectFill
        clipsToBounds = true
        backgroundColor = .secondarySystemFill
        // Самостоятельным элементом доступности view не является — озвучку даёт родительская ячейка.
        isAccessibilityElement = false

        activityIndicator.hidesWhenStopped = true
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false
        addSubview(activityIndicator)
        NSLayoutConstraint.activate([
            activityIndicator.centerXAnchor.constraint(equalTo: centerXAnchor),
            activityIndicator.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    /// Запрашивает картинку по URL и показывает её.
    /// - Parameters:
    ///   - url: URL картинки. `nil` — сразу показать `fallback`.
    ///   - fallback: картинка-заглушка при `nil`/ошибке.
    ///   - loader: загрузчик с общим кэшем и дедупликацией.
    func setImage(from url: URL?, fallback: UIImage? = nil, loader: ImageLoading) {
        cancel()
        currentURL = url
        image = nil

        guard let url else {
            image = fallback
            activityIndicator.stopAnimating()
            return
        }

        activityIndicator.startAnimating()
        let targetURL = url
        task = Task { [weak self, weak loader] in
            guard let loader else { return }
            do {
                let loaded = try await loader.image(for: targetURL)
                // Защита от гонки: view успела перезадать URL — результат неактуален, выбрасываем.
                guard let self, self.currentURL == targetURL else { return }
                self.image = loaded
            } catch {
                guard let self, self.currentURL == targetURL else { return }
                self.image = fallback
            }
            self?.activityIndicator.stopAnimating()
        }
    }

    /// Отменяет текущую загрузку. Безопасно вызывать многократно.
    func cancel() {
        task?.cancel()
        task = nil
        activityIndicator.stopAnimating()
    }

    /// Сброс состояния при переиспользовании ячейки (`UICollectionViewCell.prepareForReuse`).
    func prepareForReuse() {
        cancel()
        currentURL = nil
        image = nil
    }
}
