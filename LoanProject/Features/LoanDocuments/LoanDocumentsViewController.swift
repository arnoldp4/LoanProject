//
//  LoanDocumentsViewController.swift
//  LoanProject
//

import Combine
import QuickLook
import UIKit

/// Requirement 3: shows the loan's documents, opens one in QuickLook, or shows
/// a message when the loan has none.
final class LoanDocumentsViewController: UIViewController {

    private enum Section {
        case main
    }

    private let viewModel: LoanDocumentsViewModel
    private var cancellables = Set<AnyCancellable>()

    /// Retained for the QuickLook data source, which does not copy it.
    private var previewURL: URL?

    private lazy var collectionView: UICollectionView = {
        var configuration = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        let layout = UICollectionViewCompositionalLayout.list(using: configuration)

        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.delegate = self
        collectionView.backgroundColor = .systemGroupedBackground
        return collectionView
    }()

    private lazy var dataSource = makeDataSource()
    private let statusView = StatusView()

    init(viewModel: LoanDocumentsViewModel) {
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

        view.addAutoLayoutSubview(statusView)
        statusView.pinEdges(to: view.safeAreaLayoutGuide)
        statusView.backgroundColor = .systemGroupedBackground
        statusView.isHidden = true

        bind()
        viewModel.onViewDidLoad()
    }

    private func bind() {
        viewModel.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in self?.render(state) }
            .store(in: &cancellables)

        viewModel.previewDocument
            .receive(on: DispatchQueue.main)
            .sink { [weak self] url in self?.presentPreview(for: url) }
            .store(in: &cancellables)

        viewModel.presentError
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in self?.presentAlert(for: error) }
            .store(in: &cancellables)
    }

    // MARK: - Rendering

    private func render(_ state: ViewState<[LoanDocumentRow]>) {
        switch state {
        case .idle, .loading:
            statusView.isHidden = true
            apply([])

        case .loaded(let rows):
            statusView.isHidden = true
            apply(rows)

        case .empty(let content):
            apply([])
            statusView.isHidden = false
            statusView.configure(.message(content, actionTitle: nil))

        case .failed(let error):
            apply([])
            statusView.isHidden = false
            statusView.configure(
                .message(
                    EmptyContent(
                        title: "Couldn't load documents",
                        message: error.localizedDescription,
                        systemImageName: "exclamationmark.triangle"
                    ),
                    actionTitle: nil
                )
            )
        }
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, LoanDocumentRow> {
        let registration = UICollectionView.CellRegistration<UICollectionViewListCell, LoanDocumentRow> { cell, _, row in
            var content = UIListContentConfiguration.subtitleCell()
            content.text = row.title
            content.secondaryText = row.subtitle
            content.image = UIImage(systemName: row.systemImageName)
            cell.contentConfiguration = content

            if row.isDownloading {
                let spinner = UIActivityIndicatorView(style: .medium)
                spinner.startAnimating()
                cell.accessories = [.customView(configuration: .init(customView: spinner, placement: .trailing()))]
            } else {
                cell.accessories = [.disclosureIndicator()]
            }

            cell.accessibilityLabel = "\(row.title), \(row.subtitle)"
            cell.accessibilityTraits.insert(.button)
        }

        return UICollectionViewDiffableDataSource<Section, LoanDocumentRow>(collectionView: collectionView) {
            collectionView, indexPath, row in
            collectionView.dequeueConfiguredReusableCell(using: registration, for: indexPath, item: row)
        }
    }

    private func apply(_ rows: [LoanDocumentRow]) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, LoanDocumentRow>()
        snapshot.appendSections([.main])
        snapshot.appendItems(rows, toSection: .main)
        // Rows carry their own download flag, so a state change is a diff.
        // Animation is off because that reads as a replace, not a move.
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    // MARK: - Preview

    private func presentPreview(for url: URL) {
        previewURL = url
        let previewController = QLPreviewController()
        previewController.dataSource = self
        navigationController?.pushViewController(previewController, animated: true)
    }

    private func presentAlert(for error: APIError) {
        let alert = UIAlertController(
            title: "Couldn't open document",
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UICollectionViewDelegate

extension LoanDocumentsViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let row = dataSource.itemIdentifier(for: indexPath) else { return }
        viewModel.selectDocument(id: row.id)
    }
}

// MARK: - QLPreviewControllerDataSource

extension LoanDocumentsViewController: QLPreviewControllerDataSource {
    func numberOfPreviewItems(in controller: QLPreviewController) -> Int {
        previewURL == nil ? 0 : 1
    }

    func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
        // Unreachable while previewURL is nil: the count above is then 0.
        (previewURL ?? URL(fileURLWithPath: "/dev/null")) as QLPreviewItem
    }
}
