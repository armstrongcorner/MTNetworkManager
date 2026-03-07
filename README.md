# MTNetworkManager

A lightweight networking library built with `async/await`, providing generic `GET`, `POST`, and `DELETE` request APIs with unified error handling.

## Features

- Built on Swift Concurrency (`async/await`)
- Thread-safe `MTApiClient` implemented as an `actor`
- Generic request/response models using `Codable`
- Unified error type: `MTApiError`
- Injectable `URLSession` for easier unit testing

## Requirements

- Swift 6.2+
- iOS 13+
- macOS 10.15+
- tvOS 13+
- watchOS 6+

## Installation (Swift Package Manager)

Add the package in Xcode via `Add Package Dependencies`, or configure it in `Package.swift`:

```swift
dependencies: [
    .package(url: "<YOUR_REPO_URL>", from: "1.0.0")
]
```

Then add `MTNetworkManager` to your target dependencies:

```swift
.target(
    name: "YourTarget",
    dependencies: ["MTNetworkManager"]
)
```

## Quick Start

### 1. Define models

```swift
import Foundation

struct User: Codable, Sendable {
    let id: Int
    let name: String
}

struct CreateUserRequest: Codable, Sendable {
    let name: String
}
```

### 2. Create client

```swift
import MTNetworkManager

let apiClient = MTApiClient()
```

### 3. GET request

```swift
let user = try await apiClient.get(
    urlString: "https://example.com/user/1",
    responseType: User.self
)
```

### 4. POST request

```swift
let createdUser = try await apiClient.post(
    urlString: "https://example.com/users",
    body: CreateUserRequest(name: "Armstrong"),
    responseType: User.self
)
```

### 5. DELETE request

```swift
let result = try await apiClient.delete(
    urlString: "https://example.com/users/1",
    body: Optional<CreateUserRequest>.none,
    responseType: User.self
)
```

## Optional Parameters

All request methods support:

- `headers: [String: String]?` for custom headers
- `timeout: TimeInterval` request timeout (default: `120` seconds)

Example:

```swift
let user = try await apiClient.get(
    urlString: "https://example.com/user/1",
    headers: ["Authorization": "Bearer token"],
    timeout: 30,
    responseType: User.self
)
```

## Error Handling

`MTApiError` includes:

- `invalidUrl`
- `encodingFailed(String)`
- `decodingFailed(String)`
- `invalidResponse`
- `httpErrorCode(Int)`

Example:

```swift
do {
    let user = try await apiClient.get(
        urlString: "https://example.com/user/1",
        responseType: User.self
    )
    print(user as Any)
} catch let error as MTApiError {
    switch error {
    case .invalidUrl:
        print("Invalid URL")
    case .httpErrorCode(let code):
        print("HTTP error code: \(code)")
    case .encodingFailed(let message), .decodingFailed(let message):
        print("Serialization error: \(message)")
    case .invalidResponse:
        print("Invalid response type")
    }
} catch {
    print("Unknown error: \(error)")
}
```

## Testing

The project includes `MTNetworkManagerTests`, using a custom `MockURLProtocol` to simulate networking behavior.

Run tests with:

```bash
swift test
```

Or run the test target directly in Xcode.

