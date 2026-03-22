//
//  MTRequestAdapter.swift
//  MTNetworkManager
//
//  Created by Armstrong Liu on 14/03/2026.
//

import Foundation

package protocol MTRequestAdapter: Sendable {
    func adapt(_ request: URLRequest, context: MTRequestContext) async throws -> URLRequest
}
