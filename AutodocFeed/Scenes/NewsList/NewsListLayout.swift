//
//  NewsListLayout.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit

/// Фабрика адаптивного `UICollectionViewCompositionalLayout` для ленты.
///
/// Число колонок выбирается от ширины контейнера, а не от идиомы устройства —
/// это корректно работает и в split view на iPad, и в Slide Over, и в Mac Catalyst:
/// - <600 pt — одна колонка (iPhone, компактный split);
/// - 600..<900 pt — две колонки (iPad portrait);
/// - ≥900 pt — три колонки (iPad landscape, широкий экран).
enum NewsListLayout {
    static func make() -> UICollectionViewCompositionalLayout {
        let configuration = UICollectionViewCompositionalLayoutConfiguration()
        configuration.interSectionSpacing = 0

        let layout = UICollectionViewCompositionalLayout(
            sectionProvider: { _, environment in
                let width = environment.container.effectiveContentSize.width
                let columns: Int
                switch width {
                case ..<600: columns = 1
                case 600..<900: columns = 2
                default: columns = 3
                }

                // Высота `estimated` — ячейки растягиваются под реальный текст (Dynamic Type/длинный заголовок).
                let itemSize = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1.0 / CGFloat(columns)),
                    heightDimension: .estimated(260)
                )
                let item = NSCollectionLayoutItem(layoutSize: itemSize)

                let groupSize = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1.0),
                    heightDimension: .estimated(260)
                )
                let group = NSCollectionLayoutGroup.horizontal(
                    layoutSize: groupSize,
                    repeatingSubitem: item,
                    count: columns
                )
                group.interItemSpacing = .fixed(12)

                let section = NSCollectionLayoutSection(group: group)
                section.interGroupSpacing = 12
                section.contentInsets = NSDirectionalEdgeInsets(
                    top: 12,
                    leading: 16,
                    bottom: 24,
                    trailing: 16
                )

                // Футер секции — место под paging-спиннер.
                let footerSize = NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1.0),
                    heightDimension: .absolute(44)
                )
                let footer = NSCollectionLayoutBoundarySupplementaryItem(
                    layoutSize: footerSize,
                    elementKind: UICollectionView.elementKindSectionFooter,
                    alignment: .bottom
                )
                section.boundarySupplementaryItems = [footer]

                return section
            },
            configuration: configuration
        )
        return layout
    }
}
