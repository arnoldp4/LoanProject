//
//  JSONDecoder+Loans.swift
//  LoanProject
//

import Foundation

extension JSONDecoder {
    /// Decoder configured for the loans payload.
    ///
    /// `dueDate` arrives as `yyyy-MM-dd` with no time zone, so it is parsed in
    /// UTC with a fixed POSIX locale; otherwise the device locale (e.g. a
    /// Buddhist or Japanese calendar) would change the parsed value.
    static let loans: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(.loanDueDate)
        return decoder
    }()
}

extension DateFormatter {
    static let loanDueDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
