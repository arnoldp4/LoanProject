//
//  Borrower.swift
//  LoanProject
//

import Foundation

struct Borrower: Decodable, Hashable {
    let id: String
    let name: String
    let email: String
    let creditScore: Int
}
