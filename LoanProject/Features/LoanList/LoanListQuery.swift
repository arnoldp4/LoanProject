//
//  LoanListQuery.swift
//  LoanProject
//

import Foundation

/// How the list is ordered.
///
/// Every comparator falls back to borrower name and then id, because
/// `Array.sorted(by:)` is not guaranteed to be stable: without a tie-breaker
/// equal rows could swap positions between two applications of the same sort,
/// which shows up as rows shuffling under the diffable data source's animation.
enum LoanSortOption: CaseIterable {
    case amountDescending
    case amountAscending
    case termAscending
    case termDescending
    case riskAscending
    case creditScoreDescending
    case purposeAscending

    var title: String {
        switch self {
        case .amountDescending: return "Amount: high to low"
        case .amountAscending: return "Amount: low to high"
        case .termAscending: return "Term: short to long"
        case .termDescending: return "Term: long to short"
        case .riskAscending: return "Risk: safest first"
        case .creditScoreDescending: return "Credit score: high to low"
        case .purposeAscending: return "Purpose: A to Z"
        }
    }

    fileprivate func areInIncreasingOrder(_ lhs: Loan, _ rhs: Loan) -> Bool {
        switch self {
        case .amountDescending:
            if lhs.amount != rhs.amount { return lhs.amount > rhs.amount }
        case .amountAscending:
            if lhs.amount != rhs.amount { return lhs.amount < rhs.amount }
        case .termAscending:
            if lhs.term != rhs.term { return lhs.term < rhs.term }
        case .termDescending:
            if lhs.term != rhs.term { return lhs.term > rhs.term }
        case .riskAscending:
            if lhs.riskRating != rhs.riskRating { return lhs.riskRating < rhs.riskRating }
        case .creditScoreDescending:
            if lhs.borrower.creditScore != rhs.borrower.creditScore {
                return lhs.borrower.creditScore > rhs.borrower.creditScore
            }
        case .purposeAscending:
            let comparison = lhs.purpose.localizedStandardCompare(rhs.purpose)
            if comparison != .orderedSame { return comparison == .orderedAscending }
        }
        return Self.tieBreak(lhs, rhs)
    }

    private static func tieBreak(_ lhs: Loan, _ rhs: Loan) -> Bool {
        let byName = lhs.borrower.name.localizedStandardCompare(rhs.borrower.name)
        if byName != .orderedSame { return byName == .orderedAscending }
        return lhs.id < rhs.id
    }
}

/// Search text plus the active facets, applied together to the loaded loans.
struct LoanListQuery: Equatable {
    var searchText: String = ""
    var riskRatings: Set<RiskRating> = []
    var purposes: Set<String> = []
    var sortOption: LoanSortOption = .amountDescending

    var hasActiveFilters: Bool { !riskRatings.isEmpty || !purposes.isEmpty }

    var isNarrowed: Bool {
        hasActiveFilters || !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    func apply(to loans: [Loan]) -> [Loan] {
        let needle = searchText.trimmingCharacters(in: .whitespacesAndNewlines)

        return loans
            .filter { loan in
                guard riskRatings.isEmpty || riskRatings.contains(loan.riskRating) else { return false }
                guard purposes.isEmpty || purposes.contains(loan.purpose) else { return false }
                guard !needle.isEmpty else { return true }
                return loan.matches(needle)
            }
            .sorted(by: sortOption.areInIncreasingOrder)
    }
}

private extension Loan {
    /// Case- and diacritic-insensitive match across the fields a user is likely
    /// to search by.
    func matches(_ needle: String) -> Bool {
        let haystack = [borrower.name, borrower.email, purpose, riskRating.displayName]
        return haystack.contains { field in
            field.range(of: needle, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}
