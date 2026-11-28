import Foundation
@testable import AutodocFeed

final class MockHTTPClient: HTTPClient, @unchecked Sendable {
    typealias Handler = @Sendable (Endpoint, JSONDecoder) throws -> Any

    private let lock = NSLock()
    private var _handler: Handler?
    private var _calls: [Endpoint] = []

    var handler: Handler? {
        get { lock.withLock { _handler } }
        set { lock.withLock { _handler = newValue } }
    }

    var recordedCalls: [Endpoint] {
        lock.withLock { _calls }
    }

    func send<T: Decodable>(_ endpoint: Endpoint, decoder: JSONDecoder) async throws -> T {
        lock.withLock { _calls.append(endpoint) }
        guard let handler else { throw APIError.badURL }
        let value = try handler(endpoint, decoder)
        guard let typed = value as? T else {
            throw APIError.decoding
        }
        return typed
    }
}
