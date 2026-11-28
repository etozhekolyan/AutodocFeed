//
//  MessageOverlayView.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 04.11.2026.
//

import UIKit

/// Полноэкранная заглушка для состояний "ошибка" и "пусто".
/// Один компонент на два близких UX-состояния — отличаются только контентом и видимостью кнопки.
final class MessageOverlayView: UIView {
    let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    let messageLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    let actionButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.cornerStyle = .large
        config.title = String(localized: "common.retry")
        let button = UIButton(configuration: config)
        return button
    }()

    private let stack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground

        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        [titleLabel, messageLabel, actionButton].forEach { stack.addArrangedSubview($0) }
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor, constant: -16)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Показать состояние ошибки с кнопкой повторной попытки.
    /// Перед подпиской нового action удаляем все старые, чтобы не копились при повторной переконфигурации.
    func configureError(_ message: String, retry: @escaping () -> Void) {
        titleLabel.text = String(localized: "state.error.title")
        messageLabel.text = message
        actionButton.isHidden = false
        actionButton.configuration?.title = String(localized: "common.retry")
        actionButton.removeTarget(nil, action: nil, for: .allEvents)
        actionButton.addAction(UIAction { _ in retry() }, for: .touchUpInside)
    }

    /// Показать состояние "пусто" — без кнопки, только текст.
    func configureEmpty() {
        titleLabel.text = String(localized: "state.empty.title")
        messageLabel.text = String(localized: "state.empty.subtitle")
        actionButton.isHidden = true
    }
}
