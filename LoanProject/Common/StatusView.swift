//
//  StatusView.swift
//  LoanProject
//

import UIKit

/// Full-width view used for the loading, empty and failure states of every
/// screen, so those states look and behave the same everywhere.
final class StatusView: UIView {

    enum Mode {
        case loading
        case message(EmptyContent, actionTitle: String?)
    }

    /// Invoked by the action button, e.g. "Try again".
    var onAction: (() -> Void)?

    private let spinner: UIActivityIndicatorView = {
        let spinner = UIActivityIndicatorView(style: .large)
        spinner.hidesWhenStopped = true
        return spinner
    }()

    private let imageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .tertiaryLabel
        imageView.setContentHuggingPriority(.required, for: .vertical)
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private let messageLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        label.numberOfLines = 0
        return label
    }()

    private lazy var actionButton: UIButton = {
        // UIButton.Configuration is iOS 15+, so the button is styled by hand.
        let button = UIButton(type: .system)
        button.titleLabel?.font = .preferredFont(forTextStyle: .headline)
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.addTarget(self, action: #selector(actionTapped), for: .touchUpInside)
        return button
    }()

    private lazy var stackView: UIStackView = {
        let stackView = UIStackView(arrangedSubviews: [spinner, imageView, titleLabel, messageLabel, actionButton])
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 12
        stackView.setCustomSpacing(20, after: messageLabel)
        return stackView
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUpViews()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setUpViews() {
        backgroundColor = .systemBackground
        addAutoLayoutSubview(stackView)

        NSLayoutConstraint.activate([
            stackView.centerYAnchor.constraint(equalTo: centerYAnchor),
            stackView.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor, constant: -16),
            imageView.heightAnchor.constraint(equalToConstant: 48)
        ])
    }

    func configure(_ mode: Mode) {
        switch mode {
        case .loading:
            spinner.startAnimating()
            imageView.isHidden = true
            titleLabel.isHidden = true
            messageLabel.isHidden = true
            actionButton.isHidden = true

        case .message(let content, let actionTitle):
            spinner.stopAnimating()
            imageView.isHidden = false
            imageView.image = UIImage(systemName: content.systemImageName)
            titleLabel.isHidden = false
            titleLabel.text = content.title
            messageLabel.isHidden = false
            messageLabel.text = content.message
            actionButton.isHidden = actionTitle == nil
            actionButton.setTitle(actionTitle, for: .normal)
        }
    }

    @objc private func actionTapped() {
        onAction?()
    }
}
