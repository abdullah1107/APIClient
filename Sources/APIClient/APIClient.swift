import Foundation


public final class RestAPIClient: NetworkService {
    
    private let baseURL: URL
    private let headers: [String : String]
    private let timeout:TimeInterval
    private let client: any HTTPClient
    private let retryPolicy: RetryPolicy
    
    public init(baseURL: URL,
                headers: [String : String] = [:],
                timeout: TimeInterval = 30,
                client: any HTTPClient = URLSession.shared,
                retryPolicy: RetryPolicy = RetryPolicy()
    ){
        self.baseURL = baseURL
        self.headers = headers
        self.timeout = timeout
        self.client = client
        self.retryPolicy = retryPolicy
    }
    

    // MARK: - Create
    public func create<Body: Encodable, Response: Decodable>(_ path: String, body: Body, headers: [String: String] = [:], as type: Response.Type) async throws -> Response {
        
        let url = try makeURL(path)
        
        let requestBody = try encode(body)
        
        var request = makeRequest(
            "POST",
            url: url,
            body: requestBody
        )
        
        for (name, value) in headers {
               request.setValue(value, forHTTPHeaderField: name)
           }
        
        let responseData = try await send(request)
        
        return try decode(responseData)
        
        //        let request = try makeRequest("POST", url: makeURL(path), body: encode(body))
        //        return try decode(await send(request))
        
    }
    
    
    // MARK: - Read
    public func fetch<Response: Decodable>(_ path: String, id: String, as type: Response.Type = Response.self) async throws -> Response {
        
        let url = try makeURL(path, id: id)
        
        let request = makeRequest("GET", url: url)
        
        let data = try await send(request)
        
        return try decode(data)
        
        //try decode(await send(makeRequest("GET", url: makeURL(path, id: id))))
    }
    
    

    public func fetchPage<Item: Decodable & Sendable>(_ path: String, cursor: String?, limit: Int = 20, query: [String : String], as type: Item.Type) async throws -> CursorPage<Item>{
        
        guard limit > 0 else {
            throw NetworkError.invalidRequest("Limit must be positive")
        }
        
        var parameters = query
        
        parameters["limit"] = String(limit)
        parameters["cursor"] = cursor
        

        var items = parameters
            .sorted { $0.key < $1.key }
            .map {
                URLQueryItem(name: $0.key, value: $0.value)
            }

        items.append(
            URLQueryItem(name: "limit", value: String(limit))
        )

        if let cursor = cursor {
            items.append(
                URLQueryItem(name: "cursor", value: cursor)
            )
        }
        
        return try decode(await send(makeRequest("GET", url: makeURL(path, query: items))))
    }
    
    
    public func fetchAll<Item: Decodable & Sendable>(_ path: String, limit: Int = 80, query: [String: String] = [:], as type: Item.Type) async throws -> [Item]{
        
        var all:[Item] = []
        var seen: Set<String> = []
        var cursor: String?
        
        repeat{
            let page = try await fetchPage(path, cursor: cursor, limit: limit, query: query, as: type)
            all += page.items
            //allItems.append(contentsOf: page.items)
            cursor = page.nextCursor
            
            if let cursor, !seen.insert(cursor).inserted {
                throw NetworkError.repeatedCursor(cursor)
            }
            
        }while cursor != nil
        
        return all
    }
    
    
    // MARK: - Update

    public func update<Body: Encodable, Response: Decodable>(_ path: String, id: String, body: Body, method: UpdateMethod = .put, as type: Response.Type = Response.self) async throws -> Response {
        
        guard method == .put || method == .patch else {
            throw NetworkError.invalidRequest("Invalid update method")
        }
        
        let url = try makeURL(path, id: id)
        
        let requestBody = try encode(body)
        
        let request = makeRequest(
            method.rawValue,
            url: url,
            body: requestBody
        )
        
        let data = try await send(request)
        
        return try decode(data)
        
        
        //        let request = try makeRequest(method.rawValue, url: makeURL(path, id: id), body: encode(body))
        //        return try decode(await send(request))
    }
    
    // MARK: - Delete
    public func delete(_ path: String, id: String) async throws {
        
        let url = try makeURL(path, id: id)
        
        let request = makeRequest("DELETE", url: url)
        
        _ = try await send(request)
        
      //  _ = try await send(makeRequest("DELETE", url: makeRequest(path, id: id)))
    }
     
}



// ---------------------------------------------------------
//           MARK: - Helper Method
// --------------------------------------------------------

extension RestAPIClient{
    // MARK: - Building requests
    private func makeURL(_ path: String,id: String? = nil,query: [URLQueryItem] = []) throws -> URL {
        
        guard var components = URLComponents(
            url: baseURL,
            resolvingAgainstBaseURL: true
        ),
              let scheme = components.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              let host = components.host,
              !host.isEmpty,
              components.fragment == nil else {
            throw NetworkError.invalidRequest("Invalid base URL")
        }
        
        // 1. Prepare path segments
        var segments = path.split(separator: "/").map(String.init)
        
        // 2. Validate optional ID
        if let id = id {
            guard !id.isEmpty, id != ".", id != ".." else {
                throw NetworkError.invalidRequest("Invalid identifier")
            }
            
            segments.append(id)
        }
        
        // 3. Validate and encode path segments
        let allowed = CharacterSet(
            charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
        )
        
        let encoded = try segments.map { segment -> String in
            
            guard segment != ".", segment != "..",
                  let value = segment.addingPercentEncoding(
                    withAllowedCharacters: allowed
                  ) else {
                throw NetworkError.invalidRequest("Invalid path")
            }
            
            return value
        }
        
        // 4. Append path
        if !encoded.isEmpty {
            let separator = components.percentEncodedPath.hasSuffix("/")
            ? "" : "/"
            
            components.percentEncodedPath +=
            separator + encoded.joined(separator: "/")
        }
        
        // 5. Add query parameters
        if !query.isEmpty {
            components.queryItems = query
            
            components.percentEncodedQuery = components.percentEncodedQuery?
                .replacingOccurrences(of: "+", with: "%2B")
        }
        
        // 6. Validate final URL
        guard let url = components.url else {
            throw NetworkError.invalidRequest("Invalid URL")
        }
        
        return url
    }
    
    private func makeRequest(_ method: String, url: URL, body: Data? = nil) -> URLRequest {
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }
        return request
    }
    
    private func send(_ request: URLRequest) async throws -> Data {
        
        let method = request.httpMethod ?? ""
        let canRetry = ["GET", "HEAD", "DELETE"].contains(method)
        
        var retry = 0
        
        while true {
            
            try Task.checkCancellation()
            
            var retryAfter: TimeInterval?
            let failure: NetworkError
            
            do {
                
                let (data, response) = try await client.data(for: request)
                
                try Task.checkCancellation()
                
                guard let http = response as? HTTPURLResponse else {
                    throw NetworkError.invalidResponse
                }
                
                // Successful response
                if (200..<300).contains(http.statusCode) {
                    return data
                }
                
                // Resource already deleted during an earlier attempt
                if retry > 0, method == "DELETE", http.statusCode == 404 {
                    return data
                }
                
                retryAfter = http
                    .value(forHTTPHeaderField: "Retry-After")
                    .flatMap(TimeInterval.init)
                
                // Throw instead of assigning the error
                throw NetworkError.http(
                    statusCode: http.statusCode,
                    body: data
                )
                
            }catch {
                
                let failure = try handleError(error)
                
                guard canRetry,
                      retry < retryPolicy.maxRetries,
                      retryPolicy.shouldRetry(failure) else {
                    throw failure
                }
                
                try await waitForRetry(retry, retryAfter: retryAfter)
                
                retry += 1
            }
            
        }
    }
    
    private func handleError(_ error: Error) throws -> NetworkError {
        
        // Swift task cancellation
        if error is CancellationError || Task.isCancelled {
            throw CancellationError()
        }
        
        // URLSession errors
        if let urlError = error as? URLError {
            
            if urlError.code == .cancelled {
                throw CancellationError()
            }
            
            return NetworkError(urlError)
        }
        
        // Existing network errors
        let failure = (error as? NetworkError) ?? mapError(error)
        
        if case .cancelled = failure {
            throw CancellationError()
        }
        
        return failure
    }
    
    private func waitForRetry(_ retry: Int, retryAfter: TimeInterval?) async throws {
        let delay = retryPolicy.delay(forRetry: retry,retryAfter: retryAfter)
        do {
            if #available(macOS 13.0, iOS 16.0, *) {
                try await Task.sleep(for: .seconds(delay))
            } else {
                try await Task.sleep(
                    nanoseconds: UInt64(delay * 1_000_000_000)
                )
            }
        } catch {
            throw NetworkError.cancelled
        }
    }
    
    private func mapError(_ error: Error) -> NetworkError {
        
        if error is CancellationError || Task.isCancelled {
            return .cancelled
        }
        
        if let error = error as? NetworkError {
            return error
        }
        
        if let error = error as? URLError {
            return error.code == .cancelled
            ? .cancelled
            : NetworkError(error)
        }
        
        return .connectionFailed(.unknown)
    }
}
    
    // MARK: - JSON

extension RestAPIClient{
    
    private func encode<Body: Encodable>(_ body: Body) throws -> Data {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        do {
            return try encoder.encode(body)
        } catch {
            throw NetworkError.encodingFailed(String(describing: error))
        }
    }
    
    private func decode<Response: Decodable>(_ data: Data) throws -> Response {
        if let empty = EmptyResponse() as? Response { return empty }
        
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw NetworkError.decodingFailed(String(describing: error))
        }
    }
    
}

