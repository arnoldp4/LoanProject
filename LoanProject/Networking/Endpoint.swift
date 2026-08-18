//
//  Endpoint.swift
//  LoanProject
//

import Foundation

/// A request described relative to `APIConfiguration.baseURL`.
struct Endpoint {
    let path: String
    let method: String
    let queryItems: [URLQueryItem]

    init(path: String, method: String = "GET", queryItems: [URLQueryItem] = []) {
        self.path = path
        self.method = method
        self.queryItems = queryItems
    }

    func urlRequest(with configuration: APIConfiguration) throws -> URLRequest {
        guard
            let url = URL(string: path, relativeTo: configuration.baseURL),
            var components = URLComponents(url: url, resolvingAgainstBaseURL: true)
        else {
            throw APIError.unknown
        }

        if !queryItems.isEmpty {
            components.queryItems = queryItems
        }

        guard let finalURL = components.url else { throw APIError.unknown }

        var request = URLRequest(url: finalURL)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }
}

extension Endpoint {
    static let loans = Endpoint(path: "loans.json")
}
