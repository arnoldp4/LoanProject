//
//  LoanCell.swift
//  LoanProject
//

import UIKit

/// List cell showing one loan.
///
/// Subclasses `UICollectionViewListCell` (iOS 14) to inherit list behaviour -
/// separators, accessories, highlight states - while laying out custom content,
/// because `UIListContentConfiguration` cannot express the risk badge.
final class LoanCell: UICollectionViewListCell {

    private let borrowerLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 2
        return label
    }()

    private let amountLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .title3)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .label
        return label
    }()

    private let purposeLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 2
        return label
    }()

    private let metadataLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        return label
    }()

    private let riskBadge = RiskBadgeView()

    private lazy var headerStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [borrowerLabel, riskBadge])
        stack.axis = .horizontal
        stack.alignment = .firstBaseline
        stack.spacing = 8
        riskBadge.setContentHuggingPriority(.required, for: .horizontal)
        riskBadge.setContentCompressionResistancePriority(.required, for: .horizontal)
        return stack
    }()

    private lazy var contentStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [headerStack, amountLabel, purposeLabel, metadataLabel])
        stack.axis = .vertical
        stack.spacing = 4
        stack.setCustomSpacing(6, after: headerStack)
        return stack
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
        // The cell draws its own content, so the inherited automatic
        // content configuration must not overwrite it.
        automaticallyUpdatesContentConfiguration = false
        accessories = [.disclosureIndicator()]

        contentView.addAutoLayoutSubview(contentStack)
        NSLayoutConstraint.activate([
            contentStack.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            contentStack.topAnchor.constraint(equalTo: contentView.layoutMarginsGuide.topAnchor, constant: 6),
            contentStack.bottomAnchor.constraint(equalTo: contentView.layoutMarginsGuide.bottomAnchor, constant: -6),
            // Align the separator with the text rather than the cell edge.
            separatorLayoutGuide.leadingAnchor.constraint(equalTo: contentStack.leadingAnchor)
        ])

        isAccessibilityElement = true
        accessibilityTraits.insert(.button)
    }

    func configure(with viewModel: LoanRowViewModel) {
        borrowerLabel.text = viewModel.borrowerName
        amountLabel.text = viewModel.amount
        purposeLabel.text = viewModel.purpose
        metadataLabel.text = viewModel.metadata
        riskBadge.configure(title: viewModel.riskTitle, color: viewModel.riskColor)
        accessibilityLabel = viewModel.accessibilityLabel
    }
}

/// Small pill showing the risk grade.
final class RiskBadgeView: UIView {

    private let label: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .caption1)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        return label
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = 6
        addAutoLayoutSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Only `UIColor` is used - no `CGColor` on the layer - so the badge
    /// follows light/dark trait changes without a manual refresh.
    func configure(title: String, color: UIColor) {
        label.text = "Risk \(title)"
        label.textColor = color
        backgroundColor = color.withAlphaComponent(0.12)
    }
}
