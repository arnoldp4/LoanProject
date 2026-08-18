//
//  LoanDocument.swift
//  LoanProject
//

import Foundation

/// A supporting document attached to a loan.
///
/// The API returns a root-relative path (`/loans/documents/...`) rather than an
/// absolute URL, so the path is kept as-is here and resolved against the
/// environment's documents base URL by `APIConfiguration.documentURL(for:)`.
struct LoanDocument: Decodable, Hashable {
    let type: String
    let path: String

    private enum CodingKeys: String, CodingKey {
        case type
        case path = "url"
    }
}

extension LoanDocument {
    enum Kind {
        case image
        case pdf
        case other
    }

    var kind: Kind {
        switch (path as NSString).pathExtension.lowercased() {
        case "jpg", "jpeg", "png", "heic", "gif": return .image
        case "pdf": return .pdf
        default: return .other
        }
    }

    var fileName: String {
        (path as NSString).lastPathComponent
    }
}
