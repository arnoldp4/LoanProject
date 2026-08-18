//
//  LoanRepository.swift
//  LoanProject
//

import Combine
import Foundation

/// Domain-level access to loans. View models depend on this protocol, never on
/// `URLSession`, so they can be driven by a stub in tests.
protocol LoanRepository {
    func loans() -> AnyPublisher<[Loan], APIError>
    func documentData(for document: LoanDocument) -> AnyPublisher<Data, APIError>
}

final class RemoteLoanRepository: LoanRepository {
    private let client: APIClient
    private let configuration: APIConfiguration

    init(client: APIClient = URLSessionAPIClient(), configuration: APIConfiguration = .default) {
        self.client = client
        self.configuration = configuration
    }

    func loans() -> AnyPublisher<[Loan], APIError> {
        client.request(.loans, as: [Loan].self)
    }

    func documentData(for document: LoanDocument) -> AnyPublisher<Data, APIError> {
        guard let url = configuration.documentURL(for: document) else {
            return Fail(error: APIError.unknown).eraseToAnyPublisher()
        }
        return client.data(from: url)
    }
}
