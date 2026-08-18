//
//  Loan.swift
//  LoanProject
//

import Foundation

/// A single loan as returned by the p2p loans endpoint.
///
/// The JSON keys are already camelCase, so no key decoding strategy is needed.
struct Loan: Decodable, Hashable, Identifiable {
    let id: String
    let amount: Decimal
    /// Nominal interest rate as published by the API, e.g. `0.8` is rendered as "0.8%".
    let interestRate: Double
    /// Loan term in months.
    let term: Int
    let purpose: String
    let riskRating: RiskRating
    let borrower: Borrower
    let collateral: Collateral
    let documents: [LoanDocument]
    let repaymentSchedule: RepaymentSchedule
}

extension Loan {
    var hasDocuments: Bool { !documents.isEmpty }

    /// Total of every scheduled installment, used on the detail screen.
    var totalRepayment: Decimal {
        repaymentSchedule.installments.reduce(0) { $0 + $1.amountDue }
    }
}
