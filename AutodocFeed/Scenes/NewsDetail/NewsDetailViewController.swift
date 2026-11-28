//
//  NewsDetailViewController.swift
//  AutodocFeed
//
//  Created by Nickolay Vasilchenko on 31.10.2026.
//

import UIKit
import Combine
import SafariServices

/// Экран полной статьи.
/// Сразу после `viewDidLoad` показывает данные из `preview` (заголовок/картинка/дата),
/// а тело статьи дорендеривается асинхронно через `NewsDetailViewModel.load()`.
/// На ошибке — показывает `preview.description` как фолбэк, чтобы не оставлять экран пустым.
final class NewsDetailViewController: UIViewController {
    private let viewModel: NewsDetailViewModelProtocol
    private let imageLoader: ImageLoading
    private var cancellables = Set<AnyCancellable>()

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()
    private let heroImageView = AsyncImageView()
    private let categoryLabel = PaddedLabel(insets: UIEdgeInsets(top: 4, left: 8, bottom: 4, right: 8))
    private let dateLabel = UILabel()
    private let titleLabel = UILabel()
    private let bodyTextView = UITextView()
    private let loadingIndicator = UIActivityIndicatorView(style: .medium)
    private let errorStack = UIStackView()
    private let errorLabel = UILabel()
    private lazy var retryButton: UIButton = {
        var config = UIButton.Configuration.tinted()
        config.cornerStyle = .large
        config.title = String(localized: "common.retry")
        return UIButton(configuration: config)
    }()

    init(viewModel: NewsDetailViewModelProtocol, imageLoader: ImageLoading) {
        self.viewModel = viewModel
        self.imageLoader = imageLoader
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .action,
            primaryAction: UIAction { [weak self] _ in self?.presentShareSheet() }
        )
        setupLayout()
        populatePreview()
        bindViewModel()
        viewModel.load()
    }

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        heroImageView.translatesAutoresizingMaskIntoConstraints = false
        categoryLabel.translatesAutoresizingMaskIntoConstraints = false
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        retryButton.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.alignment = .fill
        contentStack.isLayoutMarginsRelativeArrangement = true
        contentStack.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 32, trailing: 16)

        heroImageView.contentMode = .scaleAspectFill
        heroImageView.layer.cornerRadius = 20
        heroImageView.layer.cornerCurve = .continuous
        heroImageView.clipsToBounds = true

        let heroContainer = UIView()
        heroContainer.translatesAutoresizingMaskIntoConstraints = false
        heroContainer.addSubview(heroImageView)
        NSLayoutConstraint.activate([
            heroImageView.topAnchor.constraint(equalTo: heroContainer.topAnchor),
            heroImageView.bottomAnchor.constraint(equalTo: heroContainer.bottomAnchor),
            heroImageView.leadingAnchor.constraint(equalTo: heroContainer.leadingAnchor),
            heroImageView.trailingAnchor.constraint(equalTo: heroContainer.trailingAnchor),
            heroImageView.heightAnchor.constraint(equalTo: heroImageView.widthAnchor, multiplier: 9.0 / 16.0)
        ])

        categoryLabel.font = .preferredFont(forTextStyle: .caption1)
        categoryLabel.adjustsFontForContentSizeCategory = true
        categoryLabel.textColor = .white
        categoryLabel.backgroundColor = .systemBlue
        categoryLabel.layer.cornerRadius = 8
        categoryLabel.layer.masksToBounds = true
        categoryLabel.setContentHuggingPriority(.required, for: .horizontal)

        dateLabel.font = .preferredFont(forTextStyle: .footnote)
        dateLabel.adjustsFontForContentSizeCategory = true
        dateLabel.textColor = .secondaryLabel

        let metaStack = UIStackView(arrangedSubviews: [categoryLabel, dateLabel, UIView()])
        metaStack.axis = .horizontal
        metaStack.spacing = 12
        metaStack.alignment = .center

        titleLabel.font = .preferredFont(forTextStyle: .title1)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0

        bodyTextView.isEditable = false
        bodyTextView.isSelectable = true
        bodyTextView.isScrollEnabled = false
        bodyTextView.dataDetectorTypes = [.link]
        bodyTextView.tintColor = .systemBlue
        bodyTextView.backgroundColor = .clear
        bodyTextView.textContainerInset = .zero
        bodyTextView.textContainer.lineFragmentPadding = 0
        bodyTextView.delegate = self
        bodyTextView.adjustsFontForContentSizeCategory = true

        loadingIndicator.hidesWhenStopped = true

        errorStack.axis = .vertical
        errorStack.spacing = 12
        errorStack.alignment = .center
        errorLabel.font = .preferredFont(forTextStyle: .body)
        errorLabel.adjustsFontForContentSizeCategory = true
        errorLabel.textColor = .secondaryLabel
        errorLabel.numberOfLines = 0
        errorLabel.textAlignment = .center
        errorStack.addArrangedSubview(errorLabel)
        errorStack.addArrangedSubview(retryButton)
        errorStack.isHidden = true

        retryButton.addAction(UIAction { [weak self] _ in
            self?.viewModel.load()
        }, for: .touchUpInside)

        [heroContainer, metaStack, titleLabel, loadingIndicator, bodyTextView, errorStack].forEach {
            contentStack.addArrangedSubview($0)
        }

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor)
        ])
    }

    /// Заполняет видимую часть экрана данными превью — тем, что уже есть на руках.
    /// Нужно, чтобы пользователь не видел пустоты на время сетевого запроса деталей.
    private func populatePreview() {
        let item = viewModel.preview
        title = item.categoryType
        heroImageView.setImage(from: item.titleImageUrl, fallback: UIImage(resource: .logo), loader: imageLoader)
        categoryLabel.text = " \(item.categoryType) "
        dateLabel.text = DateFormatting.long(item.publishedDate)
        titleLabel.text = item.title
    }

    private func bindViewModel() {
        viewModel.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.render(state: state)
            }
            .store(in: &cancellables)
    }

    /// Применяет состояние VM к UI.
    /// В состоянии ошибки используем `preview.description` как подставное тело —
    /// часто его хватает, чтобы пользователь прочитал суть новости даже без сети.
    private func render(state: NewsDetailState) {
        switch state {
        case .loading:
            loadingIndicator.startAnimating()
            bodyTextView.isHidden = true
            errorStack.isHidden = true
        case .loaded(let attributed):
            loadingIndicator.stopAnimating()
            bodyTextView.attributedText = attributed
            bodyTextView.isHidden = false
            errorStack.isHidden = true
        case .error(let message):
            loadingIndicator.stopAnimating()
            let fallback = viewModel.preview.description
            if !fallback.isEmpty {
                bodyTextView.attributedText = NSAttributedString(
                    string: fallback,
                    attributes: [
                        .font: UIFont.preferredFont(forTextStyle: .body),
                        .foregroundColor: UIColor.label
                    ]
                )
                bodyTextView.isHidden = false
            } else {
                bodyTextView.isHidden = true
            }
            errorLabel.text = message
            errorStack.isHidden = false
        }
    }

    /// Показывает системный share-sheet. На iPad popover якорится к кнопке-источнику,
    /// иначе UIKit упадёт с assertion'ом об отсутствии source rect.
    private func presentShareSheet() {
        let item = viewModel.preview
        let activity = UIActivityViewController(
            activityItems: [item.title, item.fullUrl],
            applicationActivities: nil
        )
        activity.popoverPresentationController?.barButtonItem = navigationItem.rightBarButtonItem
        present(activity, animated: true)
    }
}

// MARK: - UITextViewDelegate

extension NewsDetailViewController: UITextViewDelegate {
    /// Перехватывает тап по ссылке в теле статьи и открывает её в `SFSafariViewController`,
    /// чтобы не выкидывать пользователя из приложения.
    func textView(
        _ textView: UITextView,
        primaryActionFor textItem: UITextItem,
        defaultAction: UIAction
    ) -> UIAction? {
        guard case .link(let url) = textItem.content else { return defaultAction }
        return UIAction { [weak self] _ in
            let safari = SFSafariViewController(url: url)
            self?.present(safari, animated: true)
        }
    }
}
