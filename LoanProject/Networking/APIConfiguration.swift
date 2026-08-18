//
//  APIConfiguration.swift
//  LoanProject
//

import Foundation

/// Hosts and paths the app talks to.
///
/// The task supplies one JSON endpoint on raw.githubusercontent.com. Documents
/// are published in the same repository, but the payload refers to them with a
/// root-relative path, so the repository root is kept separately as the base
/// for resolving document URLs.
struct APIConfiguration {
    let baseURL: URL
    let documentsBaseURL: URL

    static let `default` = APIConfiguration(
        baseURL: URL(string: "https://raw.githubusercontent.com/andreascandle/p2p_json_test/main/api/json/")!,
        documentsBaseURL: URL(string: "https://raw.githubusercontent.com/andreascandle/p2p_json_test/main")!
    )

    /// Resolves the API's root-relative document path into an absolute URL.
    func documentURL(for document: LoanDocument) -> URL? {
        guard var components = URLComponents(url: documentsBaseURL, resolvingAgainstBaseURL: false) else {
            return nil
        }
        components.path = components.path + (document.path.hasPrefix("/") ? document.path : "/" + document.path)
        return components.url
    }
}
