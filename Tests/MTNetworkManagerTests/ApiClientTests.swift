//
//  ApiClientTests.swift
//  TrackerParentTests
//
//  Created by Armstrong Liu on 19/04/2025.
//

import XCTest
@testable import MTNetworkManager

private struct MockAccessTokenProvider: MTAccessTokenProvider {
    let token: String?

    func accessToken() async throws -> String? {
        token
    }
}

final class ApiClientTests: XCTestCase {
    var sut: MTApiClient!
    var mockUrlSession: URLSession!
    
    override func setUpWithError() throws {
        try super.setUpWithError()
        
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        mockUrlSession = URLSession(configuration: config)
        sut = MTApiClient(urlSession: mockUrlSession)
    }

    override func tearDownWithError() throws {
        mockUrlSession = nil
        sut = nil
        MockURLProtocol.clearRequestHandler()
        
        try super.tearDownWithError()
    }
    
    func test_MTApiClient_httpGetRequest_shouldSuccess() async {
        do {
            // Given
            let mockReturnData = try JSONEncoder().encode(mockSuccessResponse)
            
            MockURLProtocol.setRequestHandler { request in
                let resp = HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type":"application/json"]
                )!
                return (resp, mockReturnData)
            }
            
            // When
            let result = try await sut.get(urlString: "https://example.com", responseType: MockValidResponse.self)
            
            // Then
            XCTAssertEqual(result?.isSuccess, true, "Get request should be successful.")
            XCTAssertNotNil(result?.value, "Get request should return a non-nil value.")
            XCTAssertNil(result?.failureReason, "Get request should return no failureReason.")
        } catch {
            XCTFail("Unexpected error: \(error).")
        }
    }
    
    func test_MTApiClient_httpGetRequest_shouldThrowsInvalidUrlError() async throws {
        // Given
        let cleanConfig = URLSessionConfiguration.ephemeral
        cleanConfig.protocolClasses = []
        let cleanSession = URLSession(configuration: cleanConfig)
        sut = MTApiClient(urlSession: cleanSession)
        
        do {
            // When
            _ = try await sut.get(
                urlString: "not a valid url",
                responseType: String.self
            )
            XCTFail("Expected MTApiError.invalidUrl to be thrown")
        } catch let error as MTApiError {
            // Then
            XCTAssertEqual(error, .invalidUrl, "Get request failed with invalid url error")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func test_MTApiClient_httpPostRequest_shouldThrowsEncodingRequestBodyError() async {
        // Given
        struct FailingEncodable: Codable {
            // Mock encode func when use JSONEncoder().encode
            func encode(to encoder: Encoder) throws {
                throw NSError(domain: "TestDomain", code: 1, userInfo: nil)
            }
        }
        
        do {
            // When
            _ = try await sut.post(
                urlString: "https://example.com",
                body: FailingEncodable(),
                responseType: String.self
            )
            XCTFail("Expected MTApiError.encodingFailed to be thrown")
        } catch let error as MTApiError {
            // Then
            if case .encodingFailed(let errMsg) = error {
                XCTAssert(errMsg.contains("Failed to encode body"), "Expected encodingFailed error with proper message")
            } else {
                XCTFail("Unexpected ApiError case: \(error)")
            }
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    func test_MTApiClient_httpGetRequest_shouldThrowsDecodingResponseError() async {
        do {
            // Given
            let mockBadReturnData = "Invalid JSON".data(using: .utf8)!
            
            MockURLProtocol.setRequestHandler { request in
                let resp = HTTPURLResponse(
                    url: request.url!,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: ["Content-Type":"application/json"]
                )!
                return (resp, mockBadReturnData)
            }
            
            // When
            _ = try await sut.get(urlString: "https://example.com", responseType: String.self)
            XCTFail("Expected MTApiError.decodingFailed to be thrown")
        } catch let error as MTApiError {
            // Then
            if case .decodingFailed(let errMsg) = error {
                XCTAssert(errMsg.contains("Failed to decode response data"), "Get request failed to decode response data.")
            } else {
                XCTFail("Unexpected ApiError case: \(error).")
            }
        } catch {
            XCTFail("Unexpected error: \(error).")
        }
    }
    
    func test_MTApiClient_httpGetRequest_shouldThrowsInvalidResponse() async throws {
        // Given
        MockURLProtocol.setRequestHandler { request in
            let response = URLResponse(
                url: request.url!,
                mimeType: nil,
                expectedContentLength: 0,
                textEncodingName: nil
            )
            return (response, nil)
        }

        do {
            // When
            _ = try await sut.get(urlString: "https://example.com", responseType: String.self)
            XCTFail("Expected MTApiError.invalidResponse to be thrown")
        } catch let error as MTApiError {
            XCTAssertEqual(error, .invalidResponse, "Get request failed with invalid response error.")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
    
    func test_MTApiClient_httpGetRequest_shouldThrowHttpErrorWithStatusCodeAndData() async {
        let errorData = #"{"message":"not found"}"#.data(using: .utf8)

        do {
            // Given
            MockURLProtocol.setRequestHandler { request in
                let resp = HTTPURLResponse(
                    url: request.url!,
                    statusCode: 404,
                    httpVersion: nil,
                    headerFields: nil
                )!
                return (resp, errorData)
            }
            
            // When
            _ = try await sut.get(urlString: "https://example.com", responseType: String.self)
            XCTFail("Expected httpError(statusCode:data:) with 404")
        } catch let error as MTApiError {
            // Then
            XCTAssertEqual(
                error,
                .httpError(statusCode: 404, data: errorData),
                "Get request should preserve the 404 status code and response data."
            )
        } catch {
            XCTFail("Unexpected error: \(error).")
        }
    }

    func test_MTApiClient_defaultHeadersAdapter_shouldSetDefaultHeadersAndRespectOverrides() async {
        // Given
        let expectedAppVersion = "9.9.9"
        sut = MTApiClient(
            urlSession: mockUrlSession,
            requestAdapters: [
                MTDefaultHeadersAdapter(appVersion: expectedAppVersion)
            ]
        )

        MockURLProtocol.setRequestHandler { request in
            // Then
            XCTAssertEqual(request.value(forHTTPHeaderField: "Accept"), "text/plain")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
            XCTAssertEqual(request.value(forHTTPHeaderField: "x-app-os"), "iOS")
            XCTAssertEqual(request.value(forHTTPHeaderField: "x-app-version"), expectedAppVersion)

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, try JSONEncoder().encode(mockSuccessResponse))
        }

        do {
            // When
            let result = try await sut.get(
                urlString: "https://example.com",
                headers: ["Accept": "text/plain"],
                responseType: MockValidResponse.self
            )
            
            // Then
            XCTAssertEqual(result?.isSuccess, true)
        } catch {
            XCTFail("Unexpected error: \(error).")
        }
    }

    func test_MTApiClient_accessTokenProvider_shouldSetAuthorizationHeader() async {
        // Given
        let expectedToken = "abc123"
        sut = MTApiClient(
            urlSession: mockUrlSession,
            accessTokenProvider: MockAccessTokenProvider(token: expectedToken)
        )

        MockURLProtocol.setRequestHandler { request in
            // Then
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer \(expectedToken)")

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, try JSONEncoder().encode(mockSuccessResponse))
        }

        do {
            // When
            let result = try await sut.get(
                urlString: "https://example.com",
                responseType: MockValidResponse.self
            )
            
            // Then
            XCTAssertEqual(result?.isSuccess, true)
        } catch {
            XCTFail("Unexpected error: \(error).")
        }
    }

    func test_MTApiClient_accessTokenProvider_shouldNotOverrideAuthorizationHeader() async {
        // Given
        sut = MTApiClient(
            urlSession: mockUrlSession,
            accessTokenProvider: MockAccessTokenProvider(token: "abc123")
        )

        MockURLProtocol.setRequestHandler { request in
            // Then
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Basic custom-token")

            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, try JSONEncoder().encode(mockSuccessResponse))
        }

        do {
            // When
            let result = try await sut.get(
                urlString: "https://example.com",
                headers: ["Authorization": "Basic custom-token"],
                responseType: MockValidResponse.self
            )
            
            // Then
            XCTAssertEqual(result?.isSuccess, true)
        } catch {
            XCTFail("Unexpected error: \(error).")
        }
    }
}
