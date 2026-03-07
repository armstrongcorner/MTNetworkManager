//
//  MockURLProtocol.swift
//  TrackerParent
//
//  Created by Armstrong Liu on 19/04/2025.
//

import Foundation

private final class HandlerStore: @unchecked Sendable {
    typealias RequestHandler = @Sendable (URLRequest) throws -> (URLResponse, Data?)

    private let lock = NSLock()
    private var handler: RequestHandler?

    func set(_ newValue: RequestHandler?) {
        lock.lock()
        handler = newValue
        lock.unlock()
    }

    func get() -> RequestHandler? {
        lock.lock()
        let value = handler
        lock.unlock()
        return value
    }
}

final class MockURLProtocol: URLProtocol {
    typealias RequestHandler = @Sendable (URLRequest) throws -> (URLResponse, Data?)

    private static let store = HandlerStore()

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = MockURLProtocol.store.get() else {
            fatalError("MockURLProtocol needs a handler to be set")
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            if let data = data {
                client?.urlProtocol(self, didLoad: data)
            }
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

extension MockURLProtocol {
    static func setRequestHandler(_ handler: RequestHandler?) {
        store.set(handler)
    }

    static func clearRequestHandler() {
        store.set(nil)
    }
}
