//
//  PagingFooterView.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit

/// Футер секции, показывающий спиннер при подгрузке следующей страницы ленты.
/// Отображается только когда реально идёт загрузка — в остальное время скрыт за счёт `hidesWhenStopped`.
final class PagingFooterView: UICollectionReusableView {
    static let reuseIdentifier = "PagingFooterView"
    private let indicator = UIActivityIndicatorView(style: .medium)

    override init(frame: CGRect) {
        super.init(frame: frame)
        indicator.hidesWhenStopped = true
        indicator.translatesAutoresizingMaskIntoConstraints = false
        addSubview(indicator)
        NSLayoutConstraint.activate([
            indicator.centerXAnchor.constraint(equalTo: centerXAnchor),
            indicator.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Включает/выключает анимацию спиннера в футере.
    func setLoading(_ loading: Bool) {
        if loading { indicator.startAnimating() } else { indicator.stopAnimating() }
    }
}
