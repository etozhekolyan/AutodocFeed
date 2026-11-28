//
//  LoadingOverlayView.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 04.11.2026.
//

import UIKit

/// Полноэкранный оверлей со спиннером — для первичной загрузки списка,
/// когда ещё нечего показать под лоадером.
final class LoadingOverlayView: UIView {
    private let indicator = UIActivityIndicatorView(style: .large)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        indicator.translatesAutoresizingMaskIntoConstraints = false
        addSubview(indicator)
        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
        indicator.startAnimating()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}
