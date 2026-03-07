//
//  MockValidResponse.swift
//  MTNetworkManager
//
//  Created by Armstrong Liu on 07/03/2026.
//

import Foundation

struct MockValidResponse: Codable & Sendable {
    let isSuccess: Bool
    let failureReason: String?
    let value: Data?
}

let mockSuccessResponse = MockValidResponse(isSuccess: true, failureReason: nil, value: Data())
let mockFailureResponse = MockValidResponse(isSuccess: false, failureReason: "Test Failure", value: nil)
