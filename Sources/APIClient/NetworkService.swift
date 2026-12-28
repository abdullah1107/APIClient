//
//  File.swift
//  APIClient
//
//  Created by Muhammad Mamun on 12/26/26.
//

import Foundation


protocol NetworkService: Sendable {
    
    func create<Body: Encodable, Response: Decodable & Sendable>(
        _ path: String, body: Body, headers: [String:String],as type: Response.Type)
    async throws -> Response
    
    func fetch<Response: Decodable & Sendable>(
        _ path: String, id: String, as type: Response.Type
    ) async throws -> Response
    
    func fetchPage<Item: Decodable & Sendable>(
        _ path: String, cursor: String?, limit: Int, query: [String: String], as type: Item.Type
    ) async throws -> CursorPage<Item>
    
    func fetchAll<Item: Decodable & Sendable>(
        _ path: String, limit: Int, query: [String: String], as type: Item.Type
    ) async throws -> [Item]

    func update<Body: Encodable, Response: Decodable>(
        _ path: String, id: String, body: Body, method: UpdateMethod, as type: Response.Type
    ) async throws -> Response

    func delete(_ path: String, id: String) async throws

}

// Use as the response type when the server's reply has no useful body.
public struct EmptyResponse: Decodable, Sendable {
    public init() {}
}



