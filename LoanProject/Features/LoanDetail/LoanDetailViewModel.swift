//
//  LoanDetailViewModel.swift
//  LoanProject
//

import Foundation

/// Builds the detail screen's sections from a `Loan`.
///
/// The list screen already carries the full loan object, so this screen needs
/// no request of its own: the view model is a pure transformation from model to
/// formatted sections, which keeps it trivially testable.
final class LoanDetailViewModel {

    struct Section: Hashable {
        let id: String
        let title: String
        let footer: String?
        let items: [Item]
    }

    enum Item: Hashable {
        /// A label/value row.
        case field(id: String, title: String, value: String)
        /// The entry point to requirement 3.
        case documents(count: Int)
    }

    let loan: Loan

    var title: String { loan.borrower.name }

    private(set) lazy var sections: [Section] = makeSections()

    init(loan: Loan) {
        self.loan = loan
    }

    private func makeSections() -> [Section] {
        [
            Section(
                id: "borrower",
                title: "Borrower",
                footer: nil,
                items: [
                    .field(id: "borrower.name", title: "Name", value: loan.borrower.name),
                    .field(id: "borrower.email", title: "Email", value: loan.borrower.email),
                    .field(id: "borrower.creditScore", title: "Credit score", value: "\(loan.borrower.creditScore)")
                ]
            ),
            Section(
                id: "loan",
                title: "Loan",
                footer: nil,
                items: [
                    .field(id: "loan.amount", title: "Amount", value: Formatters.money(loan.amount)),
                    .field(id: "loan.rate", title: "Interest rate", value: Formatters.percent(loan.interestRate)),
                    .field(id: "loan.term", title: "Term", value: Formatters.term(months: loan.term)),
                    .field(id: "loan.purpose", title: "Purpose", value: loan.purpose),
                    .field(id: "loan.risk", title: "Risk rating", value: loan.riskRating.displayName)
                ]
            ),
            Section(
                id: "collateral",
                title: "Collateral",
                footer: nil,
                items: [
                    .field(id: "collateral.type", title: "Type", value: loan.collateral.type),
                    .field(id: "collateral.value", title: "Value", value: Formatters.money(loan.collateral.value))
                ]
            ),
            repaymentSection(),
            documentsSection()
        ]
    }

    private func repaymentSection() -> Section {
        let installments = loan.repaymentSchedule.installments
        guard !installments.isEmpty else {
            return Section(
                id: "repayment",
                title: "Repayment schedule",
                footer: nil,
                items: [.field(id: "repayment.empty", title: "No installments scheduled", value: "")]
            )
        }

        // Index is part of the row id: two installments can share a due date and
        // amount, and the diffable data source requires unique identifiers.
        let items = installments.enumerated().map { index, installment in
            Item.field(
                id: "repayment.\(index)",
                title: Formatters.date(installment.dueDate),
                value: Formatters.money(installment.amountDue)
            )
        }

        return Section(
            id: "repayment",
            title: "Repayment schedule",
            footer: "\(installments.count) installments · \(Formatters.money(loan.totalRepayment)) total",
            items: items
        )
    }

    private func documentsSection() -> Section {
        Section(
            id: "documents",
            title: "Documents",
            footer: nil,
            items: [.documents(count: loan.documents.count)]
        )
    }
}
