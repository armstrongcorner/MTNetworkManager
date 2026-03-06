//
//  File.swift
//  MTNetworkManager
//
//  Created by Armstrong Liu on 06/03/2026.
//

import Foundation

public enum MTApiError: Error, Equatable {
    case invalidUrl
    case decodingFailed(String)
    case encodingFailed(String)
    case invalidResponse
    case httpErrorCode(Int)
}

package enum HttpMethod: String {
    case get = "GET"
    case put = "PUT"
    case post = "POST"
    case delete = "DELETE"
}

public let defaultTimeout: TimeInterval = 120

public protocol MTApiClientProtocol: Sendable {
    func get<T: Codable & Sendable>(
        urlString: String,
        headers: [String : String]?,
        timeout: TimeInterval,
        responseType: T.Type
    ) async throws -> T?
    
    func post<T: Codable & Sendable, R: Codable & Sendable>(
        urlString: String,
        headers: [String : String]?,
        body: R?,
        timeout: TimeInterval,
        responseType: T.Type
    ) async throws -> T?
    
    func delete<T: Codable & Sendable, R: Codable & Sendable>(
        urlString: String,
        headers: [String : String]?,
        body: R?,
        timeout: TimeInterval,
        responseType: T.Type
    ) async throws -> T?
}

public extension MTApiClientProtocol {
    func get<T: Codable & Sendable>(
        urlString: String,
        headers: [String : String]? = nil,
        timeout: TimeInterval = defaultTimeout,
        responseType: T.Type
    ) async throws -> T? {
        try await get(urlString: urlString, headers: headers, timeout: timeout, responseType: responseType)
    }
    
    func post<T: Codable & Sendable, R: Codable & Sendable>(
        urlString: String,
        headers: [String : String]? = nil,
        body: R?,
        timeout: TimeInterval = defaultTimeout,
        responseType: T.Type
    ) async throws -> T? {
        try await post(urlString: urlString, headers: headers, body: body, timeout: timeout, responseType: responseType)
    }
    
    func delete<T: Codable & Sendable, R: Codable & Sendable>(
        urlString: String,
        headers: [String : String]? = nil,
        body: R?,
        timeout: TimeInterval = defaultTimeout,
        responseType: T.Type
    ) async throws -> T? {
        try await delete(urlString: urlString, headers: headers, body: body, timeout: timeout, responseType: responseType)
    }
}
