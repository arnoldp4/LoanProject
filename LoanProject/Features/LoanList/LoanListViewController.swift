//
//  LoanListViewController.swift
//  LoanProject
//

import Combine
import UIKit

/// Requirement 1: the list of loans, plus the search, sort and filter added for
/// requirement 4.
final class LoanListViewController: UIViewController {

    /// Navigation is delegated upwards so this screen does not need to know how
    /// the detail screen is built.
    var onSelectLoan: ((Loan) -> Void)?

    private enum Section {
        case main
    }

    private let viewModel: LoanListViewModel
    private var cancellables = Set<AnyCancellable>()

    private lazy var collectionView: UICollectionView = {
        var configuration = UICollectionLayoutListConfiguration(appearance: .plain)
        configuration.showsSeparators = true
        let layout = UICollectionViewCompositionalLayout.list(using: configuration)

        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.delegate = self
        collectionView.alwaysBounceVertical = true
        collectionView.backgroundColor = .systemBackground
        return collectionView
    }()

    private lazy var dataSource = makeDataSource()

    private let statusView = StatusView()

    private let refreshControl = UIRefreshControl()

    private lazy var searchController: UISearchController = {
        let controller = UISearchController(searchResultsController: nil)
        controller.obscuresBackgroundDuringPresentation = false
        controller.searchResultsUpdater = self
        controller.searchBar.placeholder = "Search borrower, purpose or email"
        return controller
    }()

    private lazy var sortButton = UIBarButtonItem(
        image: UIImage(systemName: "arrow.up.arrow.down"),
        menu: UIMenu(title: "Sort by", children: [])
    )

    private lazy var filterButton = UIBarButtonItem(
        image: UIImage(systemName: "line.horizontal.3.decrease.circle"),
        menu: UIMenu(title: "Filter", children: [])
    )

    init(viewModel: LoanListViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpNavigationItem()
        setUpViews()
        bind()
        rebuildMenus()
        viewModel.onViewDidLoad()
    }

    // MARK: - Setup

    private func setUpNavigationItem() {
        title = viewModel.title
        navigationItem.largeTitleDisplayMode = .always
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationItem.rightBarButtonItems = [filterButton, sortButton]
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true
    }

    private func setUpViews() {
        view.backgroundColor = .systemBackground

        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        collectionView.refreshControl = refreshControl

        view.addAutoLayoutSubview(collectionView)
        collectionView.pinEdges(to: view)

        view.addAutoLayoutSubview(statusView)
        statusView.pinEdges(to: view.safeAreaLayoutGuide)
        statusView.isHidden = true
        statusView.onAction = { [weak self] in self?.viewModel.retry() }
    }

    private func bind() {
        viewModel.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in self?.render(state) }
            .store(in: &cancellables)

        viewModel.$availablePurposes
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.rebuildMenus() }
            .store(in: &cancellables)

        viewModel.$isRefreshing
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isRefreshing in
                guard let self = self else { return }
                if !isRefreshing, self.refreshControl.isRefreshing {
                    self.refreshControl.endRefreshing()
                }
            }
            .store(in: &cancellables)

        viewModel.queryDidChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.rebuildMenus() }
            .store(in: &cancellables)
    }

    // MARK: - Rendering

    private func render(_ state: ViewState<[Loan]>) {
        switch state {
        case .idle:
            statusView.isHidden = true
            apply([])

        case .loading:
            statusView.isHidden = false
            statusView.configure(.loading)
            apply([])

        case .loaded(let loans):
            statusView.isHidden = true
            apply(loans)

        case .empty(let content):
            // The collection view keeps its (empty) snapshot underneath so the
            // search bar stays reachable while the message is shown.
            apply([])
            statusView.isHidden = false
            statusView.configure(.message(content, actionTitle: nil))

        case .failed(let error):
            apply([])
            statusView.isHidden = false
            statusView.configure(
                .message(
                    EmptyContent(
                        title: "Couldn't load loans",
                        message: error.localizedDescription,
                        systemImageName: "exclamationmark.triangle"
                    ),
                    actionTitle: "Try again"
                )
            )
        }
    }

    private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Loan> {
        let registration = UICollectionView.CellRegistration<LoanCell, Loan> { cell, _, loan in
            cell.configure(with: LoanRowViewModel(loan: loan))
        }

        return UICollectionViewDiffableDataSource<Section, Loan>(collectionView: collectionView) {
            collectionView, indexPath, loan in
            collectionView.dequeueConfiguredReusableCell(
                using: registration,
                for: indexPath,
                item: loan
            )
        }
    }

    private func apply(_ loans: [Loan]) {
        var snapshot = NSDiffableDataSourceSnapshot<Section, Loan>()
        snapshot.appendSections([.main])
        snapshot.appendItems(loans, toSection: .main)
        dataSource.apply(snapshot, animatingDifferences: !loans.isEmpty)
    }

    // MARK: - Menus

    /// iOS 14 menus are static once attached, so both menus are rebuilt from
    /// the current query whenever it changes; `UIMenu.Options.singleSelection`
    /// is iOS 15+, so the checkmarks are driven by `UIAction.state`.
    private func rebuildMenus() {
        let query = viewModel.query

        let sortActions = LoanSortOption.allCases.map { option in
            UIAction(
                title: option.title,
                state: query.sortOption == option ? .on : .off
            ) { [weak self] _ in
                self?.viewModel.select(sortOption: option)
            }
        }
        sortButton.menu = UIMenu(title: "Sort by", children: sortActions)

        let riskActions: [UIMenuElement] = [RiskRating.a, .b, .c].map { rating in
            UIAction(
                title: "Risk \(rating.displayName)",
                state: query.riskRatings.contains(rating) ? .on : .off
            ) { [weak self] _ in
                self?.viewModel.toggle(riskRating: rating)
            }
        }

        let purposeActions: [UIMenuElement] = viewModel.availablePurposes.map { purpose in
            UIAction(
                title: purpose,
                state: query.purposes.contains(purpose) ? .on : .off
            ) { [weak self] _ in
                self?.viewModel.toggle(purpose: purpose)
            }
        }

        var children: [UIMenuElement] = [
            UIMenu(title: "Risk rating", options: .displayInline, children: riskActions)
        ]
        if !purposeActions.isEmpty {
            children.append(UIMenu(title: "Purpose", options: .displayInline, children: purposeActions))
        }
        if query.hasActiveFilters {
            children.append(
                UIMenu(title: "", options: .displayInline, children: [
                    UIAction(title: "Clear filters", image: UIImage(systemName: "xmark.circle"), attributes: .destructive) { [weak self] _ in
                        self?.viewModel.clearFilters()
                    }
                ])
            )
        }

        filterButton.menu = UIMenu(title: "Filter", children: children)
        filterButton.image = UIImage(
            systemName: query.hasActiveFilters
                ? "line.horizontal.3.decrease.circle.fill"
                : "line.horizontal.3.decrease.circle"
        )
    }

    // MARK: - Actions

    @objc private func handleRefresh() {
        viewModel.refresh()
    }
}

// MARK: - UICollectionViewDelegate

extension LoanListViewController: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        collectionView.deselectItem(at: indexPath, animated: true)
        guard let loan = dataSource.itemIdentifier(for: indexPath) else { return }
        onSelectLoan?(loan)
    }
}

// MARK: - UISearchResultsUpdating

extension LoanListViewController: UISearchResultsUpdating {
    func updateSearchResults(for searchController: UISearchController) {
        viewModel.updateSearchText(searchController.searchBar.text ?? "")
    }
}
