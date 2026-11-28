//
//  NewsCell.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit

/// Ячейка новости в ленте.
/// Структура: `container` — обёртка с тенью (НЕ клипуется по cornerRadius),
/// `innerClipper` — внутренний клипер с теми же скруглениями, чтобы одновременно
/// сохранить тень и обрезать картинку по углам.
final class NewsCell: UICollectionViewCell {
    static let reuseIdentifier = "NewsCell"

    private let container = UIView()
    private let innerClipper = UIView()
    private let thumbnail = AsyncImageView()

    /// View, из которой "растёт" zoom-анимация при переходе на деталь.
    /// Берём `innerClipper`, а не `container`, потому что он имеет финальные скруглённые углы.
    var zoomSourceView: UIView { innerClipper }
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 3
        label.textColor = .label
        return label
    }()

    private let categoryLabel: PaddedLabel = {
        let label = PaddedLabel(insets: UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8))
        label.font = .preferredFont(forTextStyle: .caption2)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.backgroundColor = .systemBlue
        label.layer.cornerRadius = 6
        label.layer.masksToBounds = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        return label
    }()

    private let dateLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption1)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        return label
    }()

    private let textStack = UIStackView()
    private let metadataStack = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupHierarchy()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Сбрасывает содержимое ячейки перед переиспользованием,
    /// в том числе отменяет inflight-загрузку картинки через `AsyncImageView.prepareForReuse`.
    override func prepareForReuse() {
        super.prepareForReuse()
        thumbnail.prepareForReuse()
        titleLabel.text = nil
        categoryLabel.text = nil
        dateLabel.text = nil
    }

    private func setupHierarchy() {
        contentView.addSubview(container)
        container.translatesAutoresizingMaskIntoConstraints = false
        container.backgroundColor = .secondarySystemGroupedBackground
        container.layer.cornerRadius = 16
        container.layer.cornerCurve = .continuous
        container.clipsToBounds = false
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOffset = CGSize(width: 0, height: 2)
        container.layer.shadowRadius = 6
        container.layer.shadowOpacity = 0.08

        innerClipper.translatesAutoresizingMaskIntoConstraints = false
        innerClipper.backgroundColor = container.backgroundColor
        innerClipper.layer.cornerRadius = 16
        innerClipper.layer.cornerCurve = .continuous
        innerClipper.clipsToBounds = true
        container.addSubview(innerClipper)

        thumbnail.translatesAutoresizingMaskIntoConstraints = false
        innerClipper.addSubview(thumbnail)

        metadataStack.axis = .horizontal
        metadataStack.spacing = 8
        metadataStack.alignment = .center
        metadataStack.addArrangedSubview(categoryLabel)
        metadataStack.addArrangedSubview(dateLabel)

        textStack.axis = .vertical
        textStack.alignment = .leading
        textStack.spacing = 6
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(metadataStack)
        innerClipper.addSubview(textStack)

        NSLayoutConstraint.activate([
            container.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            container.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            container.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 4),
            container.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -4),

            innerClipper.topAnchor.constraint(equalTo: container.topAnchor),
            innerClipper.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            innerClipper.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            innerClipper.trailingAnchor.constraint(equalTo: container.trailingAnchor),

            thumbnail.topAnchor.constraint(equalTo: innerClipper.topAnchor),
            thumbnail.leadingAnchor.constraint(equalTo: innerClipper.leadingAnchor),
            thumbnail.trailingAnchor.constraint(equalTo: innerClipper.trailingAnchor),
            thumbnail.heightAnchor.constraint(equalTo: thumbnail.widthAnchor, multiplier: 9.0 / 16.0),

            textStack.topAnchor.constraint(equalTo: thumbnail.bottomAnchor, constant: 12),
            textStack.leadingAnchor.constraint(equalTo: innerClipper.leadingAnchor, constant: 14),
            textStack.trailingAnchor.constraint(equalTo: innerClipper.trailingAnchor, constant: -14),
            textStack.bottomAnchor.constraint(equalTo: innerClipper.bottomAnchor, constant: -14)
        ])
    }

    /// Заполняет ячейку данными одной новости.
    /// Параметр `imageLoader` приходит снаружи, потому что он один на весь экран
    /// (общий кэш и дедупликация запросов).
    func configure(with item: NewsItem, imageLoader: ImageLoading) {
        titleLabel.text = item.title
        categoryLabel.text = " " + item.categoryType + " "
        dateLabel.text = DateFormatting.short(item.publishedDate)
        thumbnail.setImage(from: item.titleImageUrl, fallback: UIImage(resource: .logo), loader: imageLoader)

        // Ячейка — один accessibility-элемент, чтобы VoiceOver проговаривал всё разом,
        // а не перескакивал между заголовком, категорией и датой.
        isAccessibilityElement = true
        accessibilityLabel = "\(item.title). Категория: \(item.categoryType). \(DateFormatting.short(item.publishedDate))."
        accessibilityHint = String(localized: "news_list.cell.hint")
        accessibilityTraits = .button
    }
}
