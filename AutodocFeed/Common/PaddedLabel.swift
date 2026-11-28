//
//  PaddedLabel.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 04.11.2026.
//

import UIKit

/// `UILabel` с внутренними отступами вокруг текста.
/// Нужен для тегов/бейджей, где фон должен выходить за край букв.
/// Чтобы Auto Layout учитывал отступы, переопределяем и `drawText`, и `intrinsicContentSize`.
final class PaddedLabel: UILabel {
    private let insets: UIEdgeInsets

    init(insets: UIEdgeInsets) {
        self.insets = insets
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    /// Расширяет intrinsic size на сумму горизонтальных и вертикальных отступов,
    /// иначе текст будет обрезаться по краям.
    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right,
                      height: size.height + insets.top + insets.bottom)
    }
}
