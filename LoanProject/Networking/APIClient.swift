//
//  APIClient.swift
//  LoanProject
//

import Combine
import Foundation

/// Transport-level client: builds the request, validates the response and
/// decodes the body. Knows nothing about loans.
protocol APIClient {
    func request<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) -> AnyPublisher<T, APIError>
    func data(from url: URL) -> AnyPublisher<Data, APIError>
}

final class URLSessionAPIClient: APIClient {
    private let session: URLSession
    private let configuration: APIConfiguration
    private let decoder: JSONDecoder

    init(
        session: URLSession = .shared,
        configuration: APIConfiguration = .default,
        decoder: JSONDecoder = .loans
    ) {
        self.session = session
        self.configuration = configuration
        self.decoder = decoder
    }

    func request<T: Decodable>(_ endpoint: Endpoint, as type: T.Type) -> AnyPublisher<T, APIError> {
        let request: URLRequest
        do {
            request = try endpoint.urlRequest(with: configuration)
        } catch {
            return Fail(error: APIError.map(error)).eraseToAnyPublisher()
        }

        return session.dataTaskPublisher(for: request)
            .tryMap { try Self.validate($0.data, $0.response) }
            .decode(type: T.self, decoder: decoder)
            .mapError(APIError.map)
            .eraseToAnyPublisher()
    }

    func data(from url: URL) -> AnyPublisher<Data, APIError> {
        session.dataTaskPublisher(for: url)
            .tryMap { try Self.validate($0.data, $0.response) }
            .mapError(APIError.map)
            .eraseToAnyPublisher()
    }

    private static func validate(_ data: Data, _ response: URLResponse) throws -> Data {
        guard let http = response as? HTTPURLResponse else { return data }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.server(statusCode: http.statusCode)
        }
        return data
    }
}
