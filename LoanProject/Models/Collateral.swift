//
//  Collateral.swift
//  LoanProject
//

import Foundation

struct Collateral: Decodable, Hashable {
    let type: String
    let value: Decimal
}
