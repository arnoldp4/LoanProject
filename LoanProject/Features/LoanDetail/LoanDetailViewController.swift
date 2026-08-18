//
//  LoanDetailViewController.swift
//  LoanProject
//

import UIKit

/// Requirement 2: borrower, credit score, collateral and repayment schedule for
/// one loan, plus the entry point into the documents screen (requirement 3).
final class LoanDetailViewController: UIViewController {

    var onSelectDocuments: ((Loan) -> Void)?

    private let viewModel: LoanDetailViewModel
    private lazy var dataSource = makeDataSource()

    private lazy var collectionView: UICollectionView = {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        configuration.headerMode = .supplementary
        configuration.footerMode = .supplementary
        let layout = UICollectionViewCompositionalLayout.list(using: configuration)

        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.delegate = self
        collectionView.backgroundColor = .systemGroupedBackground
        return collectionView
    }()

    init(viewModel: LoanDetailViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = viewModel.title
        navigationItem.largeTitleDisplayMode = .never
        view.backgroundColor = .systemGroupedBackground

        view.addAutoLayoutSubview(collectionView)
        collectionView.pinEdges(to: view)

        applySnapshot()
    }

    // MARK: - Data source

    private func makeDataSource() -> UICollectionViewDiffableDataSource<LoanDetailViewModel.Section, LoanDetailViewModel.Item> {
        let fieldRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, LoanDetailViewModel.Item> { cell, _, item in
            guard case .field(_, let title, let value) = item else { return }

            // valueCell keeps the label on the left and the value trailing, and
            // stacks them automatically at large accessibility text sizes.
            var content = UIListContentConfiguration.valueCell()
            content.text = title
            content.secondaryText = value
            cell.contentConfiguration = content
            cell.accessibilityLabel = value.isEmpty ? title : "\(title), \(value)"
        }

        let documentsRegistration = UICollectionView.CellRegistration<UICollectionViewListCell, LoanDetailViewModel.Item> { cell, _, item in
            guard case .documents(let count) = item else { return }

            var content = UIListContentConfiguration.valueCell()
            content.text = "Loan documents"
            content.secondaryText = count == 0 ? "None" : "\(count)"
            content.image = UIImage(systemName: "doc.text")
            cell.contentConfiguration = content

            // The row stays tappable even with no documents: requirement 3 asks
            // for a message in that case, and the documents screen shows it.
            cell.accessories = [.disclosureIndicator()]
            cell.accessibilityTraits.insert(.button)
        }

        let dataSource = UICollectionViewDiffableDataSource<LoanDetailViewModel.Section, LoanDetailViewModel.Item>(
            collectionView: collectionView
        ) { collectionView, indexPath, item in
            switch item {
            case .field:
                return collectionView.dequeueConfiguredReusableCell(using: fieldRegistration, for: indexPath, item: item)
            case .documents:
                return collectionView.dequeueConfiguredReusableCell(using: documentsRegistration, for: indexPath, item: item)
            }
        }

        let headerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] header, _, indexPath in
            guard let section = self?.viewModel.sections[indexPath.section] else { return }
            var content = UIListContentConfiguration.groupedHeader()
            content.text = section.title
            header.contentConfiguration = content
        }

        let footerRegistration = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
            elementKind: UICollectionView.elementKindSectionFooter
        ) { [weak self] footer, _, indexPath in
            var content = UIListContentConfiguration.groupedFooter()
            content.text = self?.viewModel.sections[indexPath.section].footer
            footer.contentConfiguration = content
        }

        dataSource.supplementaryViewProvider = { collectionView, kind, indexPath in
            switch kind {
            case UICollectionView.elementKindSectionHeader:
                return collectionView.dequeueConfiguredReusableSupplementary(using: headerRegistration, for: indexPath)
            default:
                return collectionView.dequeueConfiguredReusableSupplementary(using: footerRegistration, for: indexPath)
            }
        }

        return dataSource
    }

    private func applySnapshot() {
        var snapshot = NSDiffableDataSourceSnapshot<LoanDetailViewModel.Section, LoanDetailViewModel.Item>()
        snapshot.appendSections(viewModel.sections)
        for section in viewModel.sections {
            snapshot.appendItems(section.items, toSection: section)
        }
        dataSource.apply(snapshot, animatingDifferences: false)
    }
}

// MARK: - UICollectionViewDelegate

extension LoanDetailViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, shouldHighlightItemAt indexPath: IndexPath) -> Bool {
        if case .documents = dataSource.itemIdentifier(for: indexPath) { return true }
        return false
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard case .documents = dataSource.itemIdentifier(for: indexPath) else { return }
        onSelectDocuments?(viewModel.loan)
    }
}
