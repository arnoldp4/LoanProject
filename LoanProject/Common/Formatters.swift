//
//  Formatters.swift
//  LoanProject
//

import Foundation

/// Shared, pre-configured formatters.
///
/// `NumberFormatter` and `DateFormatter` are expensive to create, and these are
/// used per cell while scrolling, so they are built once here.
enum Formatters {

    /// The payload carries no currency code; USD is assumed and kept in one
    /// place so it can be swapped when the API starts sending one.
    static let currency: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    static let dueDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter
    }()

    static func money(_ value: Decimal) -> String {
        currency.string(from: NSDecimalNumber(decimal: value)) ?? "\(value)"
    }

    /// The API publishes the rate as a percentage value, so 0.8 -> "0.8%".
    static func percent(_ value: Double) -> String {
        String(format: "%g%%", value)
    }

    static func term(months: Int) -> String {
        "\(months) \(months == 1 ? "month" : "months")"
    }

    static func date(_ date: Date) -> String {
        dueDate.string(from: date)
    }
}
