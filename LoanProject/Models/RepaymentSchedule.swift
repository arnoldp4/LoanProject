//
//  RepaymentSchedule.swift
//  LoanProject
//

import Foundation

struct RepaymentSchedule: Decodable, Hashable {
    let installments: [Installment]
}

struct Installment: Decodable, Hashable {
    /// Decoded from the API's `yyyy-MM-dd` strings by `JSONDecoder.loanDecoder`.
    let dueDate: Date
    let amountDue: Decimal
}
