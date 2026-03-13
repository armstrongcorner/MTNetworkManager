//
//  File.swift
//  MTNetworkManager
//
//  Created by Armstrong Liu on 06/03/2026.
//

import Foundation

public actor MTApiClient: MTApiClientProtocol {
    private let urlSession: URLSession
    private let requestAdapters: [any MTRequestAdapter]
    
    public init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
        self.requestAdapters = [DefaultHeadersAdapter()]
    }

    package init(
        urlSession: URLSession = .shared,
        requestAdapters: [any MTRequestAdapter]
    ) {
        self.urlSession = urlSession
        self.requestAdapters = requestAdapters
    }
    
    // GET
    public func get<T: Codable & Sendable>(
        urlString: String,
        headers: [String : String]?,
        timeout: TimeInterval,
        responseType: T.Type
    ) async throws -> T? {
        return try await performRequest(
            urlString: urlString,
            method: .get,
            headers: headers,
            timeout: timeout,
            responseType: responseType
        )
    }
    
    // POST
    public func post<T: Codable & Sendable, R: Codable & Sendable>(
        urlString: String,
        headers: [String : String]?,
        body: R?,
        timeout: TimeInterval,
        responseType: T.Type
    ) async throws -> T? {
        var bodyData: Data?
        if let body {
            do {
                bodyData = try JSONEncoder().encode(body)
            } catch {
                throw MTApiError.encodingFailed("Failed to encode body: \(error)")
            }
        }

        return try await performRequest(
            urlString: urlString,
            method: .post,
            headers: headers,
            body: bodyData,
            timeout: timeout,
            responseType: responseType
        )
    }
    
    // DELETE
    public func delete<T: Codable & Sendable, R: Codable & Sendable>(
        urlString: String,
        headers: [String : String]?,
        body: R?,
        timeout: TimeInterval,
        responseType: T.Type
    ) async throws -> T? {
        var bodyData: Data?
        if let body {
            do {
                bodyData = try JSONEncoder().encode(body)
            } catch {
                throw MTApiError.encodingFailed("Failed to encode body: \(error)")
            }
        }
        
        return try await performRequest(
            urlString: urlString,
            method: .delete,
            headers: headers,
            body: bodyData,
            timeout: timeout,
            responseType: responseType
        )
    }
}

private extension MTApiClient {
    private func performRequest<T: Codable>(
        urlString: String,
        method: HttpMethod,
        headers: [String : String]? = nil,
        body: Data? = nil,
        timeout: TimeInterval,
        responseType: T.Type
    ) async throws -> T? {
        guard let url = URL(string: urlString),
              let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else {
            throw MTApiError.invalidUrl
        }
        
        var req = URLRequest(url: url)
        req.httpMethod = method.rawValue
        req.timeoutInterval = timeout

        headers?.forEach { key, value in
            req.setValue(value, forHTTPHeaderField: key)
        }

        let context = MTRequestContext(
            urlString: urlString,
            method: method,
            headers: headers,
            timeout: timeout
        )

        for adapter in requestAdapters {
            req = try await adapter.adapt(req, context: context)
        }

        // Set body
        if let body {
            req.httpBody = body
        }
        
        // Make the request
        let (data, resp) = try await urlSession.data(for: req)
        
        // No response
        guard let httpResponse = resp as? HTTPURLResponse else {
            throw MTApiError.invalidResponse
        }
        
        // Invalid http code
        guard (200...299).contains(httpResponse.statusCode) else {
            throw MTApiError.httpErrorCode(httpResponse.statusCode)
        }
        
        // Handle result data
        do {
            return try JSONDecoder().decode(responseType, from: data)
        } catch {
            throw MTApiError.decodingFailed("Failed to decode response data: \(error)")
        }
    }
}
