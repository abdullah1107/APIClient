//
//  File.swift
//  APIClient
//
//  Created by Muhammad Mamun on 12/26/26.
//

import Foundation

public enum NetworkError: Error, Equatable, Sendable {
    /// The request could not be built, for example because of an empty identifier.
    case invalidRequest(String)
    case offline
    case timedOut
    case cancelled
    /// Any other connection failure, such as an unknown host or a TLS problem.
    case connectionFailed(URLError.Code)
    case invalidResponse
    /// The server answered with a non-2xx status. `body` holds the raw response.
    case http(statusCode: Int, body: Data)
    case encodingFailed(String)
    case decodingFailed(String)
    /// The server returned a cursor it had already returned, which would loop forever.
    case repeatedCursor(String)

    init(_ error: URLError) {
        switch error.code {
        case .notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff:
            self = .offline
        case .timedOut:
            self = .timedOut
        case .cancelled:
            self = .cancelled
        default:
            self = .connectionFailed(error.code)
        }
    }
}

extension NetworkError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .invalidRequest(let reason): "Invalid request: \(reason)"
        case .offline: "You appear to be offline. Check your connection and try again."
        case .timedOut: "The request timed out. Try again."
        case .cancelled: "The request was cancelled."
        case .connectionFailed: "Could not connect to the server. Try again."
        case .invalidResponse, .decodingFailed, .repeatedCursor: "The server sent an unexpected response."
        case .http(401, _): "Please sign in again."
        case .http(403, _): "You do not have permission to do this."
        case .http(404, _): "The item was not found."
        case .http(429, _): "Too many requests. Try again shortly."
        case .http(let status, _): "The server returned an error (\(status))."
        case .encodingFailed: "The request could not be prepared."
        }
    }
}
