//
//  MTDefaultHeadersAdapter.swift
//  MTNetworkManager
//
//  Created by Armstrong Liu on 14/03/2026.
//

import Foundation

package struct MTDefaultHeadersAdapter: MTRequestAdapter {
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
