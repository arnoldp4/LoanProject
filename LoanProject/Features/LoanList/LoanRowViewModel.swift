//
//  LoanRowViewModel.swift
//  LoanProject
//

import UIKit

/// Everything one row shows, already formatted.
///
/// The cell receives this rather than a `Loan`, so formatting stays out of the
/// view layer and the row can be asserted on in tests without a collection view.
struct LoanRowViewModel: Hashable {
    let id: String
    let borrowerName: String
    let amount: String
    let purpose: String
    let metadata: String
    let riskTitle: String
    let riskColor: UIColor
    let accessibilityLabel: String

    init(loan: Loan) {
        id = loan.id
        borrowerName = loan.borrower.name
        amount = Formatters.money(loan.amount)
        purpose = loan.purpose
        metadata = "\(Formatters.percent(loan.interestRate)) · \(Formatters.term(months: loan.term))"
        riskTitle = loan.riskRating.displayName
        riskColor = loan.riskRating.tintColor
        accessibilityLabel = [
            loan.borrower.name,
            amount,
            loan.purpose,
            "\(Formatters.percent(loan.interestRate)) interest",
            Formatters.term(months: loan.term),
            "Risk rating \(loan.riskRating.displayName)"
        ].joined(separator: ", ")
    }
}

extension RiskRating {
    /// Grade colours double as a redundant cue alongside the letter itself, so
    /// the badge is still readable without colour vision.
    var tintColor: UIColor {
        switch self {
        case .a: return .systemGreen
        case .b: return .systemOrange
        case .c: return .systemRed
        case .other: return .systemGray
        }
    }
}
