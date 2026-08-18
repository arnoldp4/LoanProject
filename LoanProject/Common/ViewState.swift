//
//  ViewState.swift
//  LoanProject
//

import Foundation

/// The single value a screen renders from.
///
/// Modelling loading, empty and failure as cases of one enum (rather than
/// separate `isLoading` / `error` / `items` properties) makes impossible
/// combinations unrepresentable, and it lets requirement 3 - "if no documents
/// are available, display a message" - reuse the same path as every other
/// empty state instead of being a special case.
enum ViewState<Value> {
    case idle
    case loading
    case loaded(Value)
    case empty(EmptyContent)
    case failed(APIError)

    var value: Value? {
        if case .loaded(let value) = self { return value }
        return nil
    }

    var isLoading: Bool {
        if case .loading = self { return true }
        return false
    }
}

/// Copy for an empty state.
struct EmptyContent: Equatable {
    let title: String
    let message: String
    let systemImageName: String

    static let noDocuments = EmptyContent(
        title: "No documents",
        message: "This loan has no supporting documents attached.",
        systemImageName: "doc.text"
    )

    static let noLoans = EmptyContent(
        title: "No loans",
        message: "There are no loans to show right now.",
        systemImageName: "tray"
    )

    static let noSearchResults = EmptyContent(
        title: "No matches",
        message: "No loans match your search or filter. Try adjusting them.",
        systemImageName: "magnifyingglass"
    )
}
