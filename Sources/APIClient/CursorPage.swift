//
//  CursorPage.swift
//  RetailNetwork
//

/// One page of a cursor-based list: `{ "items": [...], "next_cursor": "abc" }
/// A missing, null or empty cursor marks the last page.
///
///

public struct CursorPage<Item: Decodable & Sendable>: Decodable, Sendable {
    public let items: [Item]
    public let nextCursor: String?

    public var hasMore: Bool { nextCursor != nil }

    public init(items: [Item], nextCursor: String?) {
        self.items = items
        self.nextCursor = nextCursor
    }

    private enum CodingKeys: String, CodingKey {
        case items, nextCursor
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        items = try container.decode([Item].self, forKey: .items)
        let cursor = try container.decodeIfPresent(String.self, forKey: .nextCursor)
        nextCursor = cursor?.isEmpty == true ? nil : cursor
    }
}
