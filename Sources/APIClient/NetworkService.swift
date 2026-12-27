//
//  File.swift
//  APIClient
//
//  Created by Muhammad Mamun on 12/26/26.
//

import Foundation


protocol NetworkService: Sendable {
    
    func create<Body: Encodable, Response: Decodable>(
        _ path: String, body: Body, as type: Response.Type)
    async throws -> Response
    
    func fetchAll<Item: Decodable & Sendable>(
        _ path: String, limit: Int, query: [String: String], as type: Item.Type
    ) async throws -> [Item]

    func fetchPage<Item: Decodable & Sendable>(
        _ path: String, cursor: String?, limit: Int, query: [String: String], as type: Item.Type
    ) async throws -> CursorPage<Item>
    
    func update<Body: Encodable, Response: Decodable>(
        _ path: String, id: String, body: Body, method: UpdateMethod, as type: Response.Type
    ) async throws -> Response

    func delete(_ path: String, id: String) async throws

}



