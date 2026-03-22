//
//  MTAuthTokenAdapter.swift
//  MTNetworkManager
//
//  Created by Armstrong Liu on 14/03/2026.
//

import Foundation

public protocol MTAccessTokenProvider: Sendable {
    func accessToken() async throws -> String?
}

package struct MTAuthTokenAdapter: MTRequestAdapter {
    private let tokenProvider: any MTAccessTokenProvider
    private let headerField: String
    private let scheme: String

    package init(
        tokenProvider: MTAccessTokenProvider,
        headerField: String = "Authorization",
        scheme: String = "Bearer"
    ) {
        self.tokenProvider = tokenProvider
        self.headerField = headerField
        self.scheme = scheme
    }

    package func adapt(_ request: URLRequest, context: MTRequestContext) async throws -> URLRequest {
        var adaptedRequest = request

        // Ensure NO such headerField('Authorization') in the client header parameters, otherwise use the header parameter 'Authorization' field
        guard adaptedRequest.value(forHTTPHeaderField: headerField) == nil else {
            return adaptedRequest
        }

        guard let token = try await tokenProvider.accessToken(), !token.isEmpty else {
            return adaptedRequest
        }

        adaptedRequest.setValue("\(scheme) \(token)", forHTTPHeaderField: headerField)
        return adaptedRequest
    }
}
