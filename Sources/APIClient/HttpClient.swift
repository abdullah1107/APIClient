//
//  File.swift
//  APIClient
//
//  Created by Muhammad Mamun on 12/26/26.
//

import Foundation


public protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}
extension URLSession: HTTPClient {}

public enum UpdateMethod: String, Sendable {
    // Replaces the whole resource.
    case put = "PUT"
    // Changes only the fields sent. Never retried automatically.
    case patch = "PATCH"
}

