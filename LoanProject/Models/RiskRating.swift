//
//  RiskRating.swift
//  LoanProject
//

import Foundation

/// Risk grade of a loan. The API currently returns A, B and C.
///
/// Decoding never fails on an unrecognised grade: an unknown value is kept in
/// `.other` so one new grade on the backend cannot break the whole list.
enum RiskRating: Hashable {
    case a
    case b
    case c
    case other(String)

    var displayName: String {
        switch self {
        case .a: return "A"
        case .b: return "B"
        case .c: return "C"
        case .other(let raw): return raw
        }
    }

    /// Lower is safer. Used for sorting, and to keep unknown grades last.
    var severity: Int {
        switch self {
        case .a: return 0
        case .b: return 1
        case .c: return 2
        case .other: return 3
        }
    }
}

extension RiskRating: Decodable {
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        switch raw.uppercased() {
        case "A": self = .a
        case "B": self = .b
        case "C": self = .c
        default: self = .other(raw)
        }
    }
}

extension RiskRating: Comparable {
    static func < (lhs: RiskRating, rhs: RiskRating) -> Bool {
        lhs.severity < rhs.severity
    }
}
