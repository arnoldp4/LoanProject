//
//  APIError.swift
//  LoanProject
//

import Foundation

/// Every failure the networking layer can surface, already shaped for the UI.
enum APIError: Error, LocalizedError, Equatable {
    /// No route to the server: offline, timed out, DNS failure.
    case offline
    case transport(URLError)
    /// A non-2xx response.
    case server(statusCode: Int)
    /// The response body did not match the expected model.
    case decoding(String)
    case unknown

    var errorDescription: String? {
        switch self {
        case .offline:
            return "You appear to be offline. Check your connection and try again."
        case .transport:
            return "We couldn't reach the server. Please try again."
        case .server(let statusCode):
            return "The server returned an error (\(statusCode)). Please try again later."
        case .decoding:
            return "We couldn't read the data we received. Please try again later."
        case .unknown:
            return "Something went wrong. Please try again."
        }
    }

    /// Detail for logs; deliberately kept out of `errorDescription`.
    var debugDetail: String {
        switch self {
        case .offline: return "offline"
        case .transport(let error): return "transport: \(error.code.rawValue) \(error.localizedDescription)"
        case .server(let statusCode): return "server: HTTP \(statusCode)"
        case .decoding(let detail): return "decoding: \(detail)"
        case .unknown: return "unknown"
        }
    }

    static func map(_ error: Error) -> APIError {
        switch error {
        case let apiError as APIError:
            return apiError
        case let urlError as URLError:
            switch urlError.code {
            case .notConnectedToInternet, .dataNotAllowed, .networkConnectionLost:
                return .offline
            default:
                return .transport(urlError)
            }
        case let decodingError as DecodingError:
            return .decoding(String(describing: decodingError))
        default:
            return .unknown
        }
    }
}
