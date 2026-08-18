//
//  LoanListViewModel.swift
//  LoanProject
//

import Combine
import Foundation

/// Drives the loan list screen.
///
/// The view model owns two pipelines:
/// 1. loading - the repository result, held in `loadState`;
/// 2. presentation - `loadState` combined with the current query, published as
///    `state` for the view controller to render.
///
/// Keeping them apart means changing a sort option or typing in the search bar
/// never re-hits the network, and a refresh does not reset the user's filters.
final class LoanListViewModel {

    // MARK: - Output

    @Published private(set) var state: ViewState<[Loan]> = .idle
    /// Purposes present in the loaded data, used to build the filter menu.
    @Published private(set) var availablePurposes: [String] = []
    @Published private(set) var isRefreshing = false
    private(set) var query = LoanListQuery()

    /// Emits whenever the query changes so the view controller can rebuild its
    /// sort and filter menus (iOS 14 has no self-updating menu).
    let queryDidChange = PassthroughSubject<LoanListQuery, Never>()

    var title: String { "Loans" }

    // MARK: - Input

    private let searchTextSubject = CurrentValueSubject<String, Never>("")
    private let querySubject: CurrentValueSubject<LoanListQuery, Never>
    private let loadState = CurrentValueSubject<ViewState<[Loan]>, Never>(.idle)

    private let repository: LoanRepository
    private let scheduler: DispatchQueue
    private var loadCancellable: AnyCancellable?
    private var cancellables = Set<AnyCancellable>()

    init(repository: LoanRepository, scheduler: DispatchQueue = .main) {
        self.repository = repository
        self.scheduler = scheduler
        self.querySubject = CurrentValueSubject(query)
        bind()
    }

    // MARK: - Actions

    func onViewDidLoad() {
        load(isRefresh: false)
    }

    func refresh() {
        load(isRefresh: true)
    }

    func retry() {
        load(isRefresh: false)
    }

    func updateSearchText(_ text: String) {
        searchTextSubject.send(text)
    }

    func select(sortOption: LoanSortOption) {
        mutateQuery { $0.sortOption = sortOption }
    }

    func toggle(riskRating: RiskRating) {
        mutateQuery { query in
            if query.riskRatings.contains(riskRating) {
                query.riskRatings.remove(riskRating)
            } else {
                query.riskRatings.insert(riskRating)
            }
        }
    }

    func toggle(purpose: String) {
        mutateQuery { query in
            if query.purposes.contains(purpose) {
                query.purposes.remove(purpose)
            } else {
                query.purposes.insert(purpose)
            }
        }
    }

    func clearFilters() {
        mutateQuery { query in
            query.riskRatings = []
            query.purposes = []
        }
    }

    // MARK: - Pipelines

    private func bind() {
        // The first value is delivered immediately so the list renders as soon
        // as it loads; only subsequent keystrokes are debounced.
        let search = Publishers.Merge(
            searchTextSubject.first(),
            searchTextSubject.dropFirst().debounce(for: .milliseconds(250), scheduler: scheduler)
        )
        .removeDuplicates()

        search
            .sink { [weak self] text in
                self?.mutateQuery(notify: false) { $0.searchText = text }
            }
            .store(in: &cancellables)

        Publishers.CombineLatest(loadState, querySubject)
            .map { loadState, query -> ViewState<[Loan]> in
                switch loadState {
                case .idle: return .idle
                case .loading: return .loading
                case .failed(let error): return .failed(error)
                case .empty(let content): return .empty(content)
                case .loaded(let loans):
                    let filtered = query.apply(to: loans)
                    guard !filtered.isEmpty else {
                        return .empty(query.isNarrowed ? .noSearchResults : .noLoans)
                    }
                    return .loaded(filtered)
                }
            }
            .receive(on: scheduler)
            .sink { [weak self] state in self?.state = state }
            .store(in: &cancellables)
    }

    private func load(isRefresh: Bool) {
        if isRefresh {
            isRefreshing = true
        } else {
            loadState.send(.loading)
        }

        // Assigning to the single-slot cancellable cancels any request already
        // in flight, so a fast pull-to-refresh cannot deliver a stale result.
        loadCancellable = repository.loans()
            .receive(on: scheduler)
            .sink(
                receiveCompletion: { [weak self] completion in
                    guard let self = self else { return }
                    self.isRefreshing = false
                    if case .failure(let error) = completion {
                        self.loadState.send(.failed(error))
                    }
                },
                receiveValue: { [weak self] loans in
                    guard let self = self else { return }
                    self.availablePurposes = Set(loans.map(\.purpose)).sorted {
                        $0.localizedStandardCompare($1) == .orderedAscending
                    }
                    self.loadState.send(loans.isEmpty ? .empty(.noLoans) : .loaded(loans))
                }
            )
    }

    private func mutateQuery(notify: Bool = true, _ mutation: (inout LoanListQuery) -> Void) {
        var updated = query
        mutation(&updated)
        guard updated != query else { return }
        query = updated
        querySubject.send(updated)
        if notify {
            queryDidChange.send(updated)
        }
    }
}
