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

package struct MTRequestContext: Sendable {
    package let urlString: String
    package let method: HttpMethod
    package let headers: [String: String]?
    package let timeout: TimeInterval

    package init(
        urlString: String,
        method: HttpMethod,
        headers: [String: String]?,
        timeout: TimeInterval
    ) {
        self.urlString = urlString
        self.method = method
        self.headers = headers
        self.timeout = timeout
    }
}

package protocol MTRequestAdapter: Sendable {
    func adapt(_ request: URLRequest, context: MTRequestContext) async throws -> URLRequest
}

package struct DefaultHeadersAdapter: MTRequestAdapter {
//    private let appVersionProvider: @Sendable () -> String
//
//    package init(appVersionProvider: @escaping @Sendable () -> String = {
//        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
//    }) {
//        self.appVersionProvider = appVersionProvider
//    }
    private let appVersion: String
    
    package init(appVersion: String = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0") {
        self.appVersion = appVersion
    }

    package func adapt(_ request: URLRequest, context: MTRequestContext) async throws -> URLRequest {
        var adaptedRequest = request
        let defaultHeaders = [
            "Content-Type": "application/json",
            "Accept": "application/json",
            "x-app-os": "iOS",
//            "x-app-version": appVersionProvider()
            "x-app-version": appVersion
        ]

        for (key, value) in defaultHeaders {
            if adaptedRequest.value(forHTTPHeaderField: key) == nil {
                adaptedRequest.setValue(value, forHTTPHeaderField: key)
            }
        }

        return adaptedRequest
    }
}

package enum HttpMethod: String, Sendable {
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
