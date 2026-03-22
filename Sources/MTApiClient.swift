//
//  File.swift
//  MTNetworkManager
//
//  Created by Armstrong Liu on 06/03/2026.
//

import Foundation
import OSLog

public actor MTApiClient: MTApiClientProtocol {
    private let urlSession: URLSession
    private let requestAdapters: [MTRequestAdapter]

    private let logger = Logger(subsystem: "MTNetworkManager", category: "MTApiClient")
    
    public init(
        urlSession: URLSession = .shared,
        accessTokenProvider: MTAccessTokenProvider? = nil
    ) {
        self.urlSession = urlSession
        var requestAdapters: [MTRequestAdapter] = [MTDefaultHeadersAdapter()]
        if let accessTokenProvider {
            requestAdapters.append(MTAuthTokenAdapter(tokenProvider: accessTokenProvider))
        }
        self.requestAdapters = requestAdapters
    }

    // The request adapters Not reveal to public usage
    package init(
        urlSession: URLSession = .shared,
        requestAdapters: [MTRequestAdapter]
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
        
        // Check returned data
        if let jsonObject = try? JSONSerialization.jsonObject(with: data) {
            logger.debug("Response JSON: \(String(describing: jsonObject), privacy: .public)")
        } else if let text = String(data: data, encoding: .utf8) {
            logger.debug("Response Text: \(text, privacy: .public)")
        } else {
            logger.debug("Response Data: \(String(describing: data), privacy: .public)")
        }
        
        // No response
        guard let httpResponse = resp as? HTTPURLResponse else {
            throw MTApiError.invalidResponse
        }
        
        // Invalid http code
        guard (200...299).contains(httpResponse.statusCode) else {
            throw MTApiError.httpError(statusCode: httpResponse.statusCode, data: data)
        }
        
        // Handle result data
        do {
            return try JSONDecoder().decode(responseType, from: data)
        } catch {
            throw MTApiError.decodingFailed("Failed to decode response data: \(error)")
        }
    }
}
