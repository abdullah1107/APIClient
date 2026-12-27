//
//  RetryPolicy.swift
//  RetailNetwork
//

import Foundation

/// Retries temporary failures with exponential backoff.
/// Only requests that are safe to repeat (GET, PUT, DELETE) are retried.
public struct RetryPolicy: Sendable {
    public var maxRetries: Int
    public var baseDelay: TimeInterval
    public var maxDelay: TimeInterval

    public init(maxRetries: Int = 2, baseDelay: TimeInterval = 0.5, maxDelay: TimeInterval = 10) {
        self.maxRetries = maxRetries
        self.baseDelay = baseDelay
        self.maxDelay = maxDelay
    }

    public static let none = RetryPolicy(maxRetries: 0)

    func shouldRetry(_ error: NetworkError) -> Bool {
        switch error {
        case .timedOut:
            true
        case .connectionFailed(let code):
            [.networkConnectionLost, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed].contains(code)
        case .http(let status, _):
            [408, 429, 500, 502, 503, 504].contains(status)
        default:
            false
        }
    }

    /// `retryAfter` is the server's `Retry-After` value in seconds, when it sent one.
    func delay(forRetry retry: Int, retryAfter: TimeInterval?) -> TimeInterval {
        let delay = retryAfter ?? baseDelay * pow(2, Double(retry))
        return min(max(delay, 0), maxDelay)
    }
}
