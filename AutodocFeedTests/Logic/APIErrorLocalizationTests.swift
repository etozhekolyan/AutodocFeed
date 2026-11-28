import Foundation
import Testing
@testable import AutodocFeed

@Suite("APIError.userMessage")
struct APIErrorLocalizationTests {

    @Test("Каждый case даёт непустое сообщение", arguments: [
        APIError.badURL,
        APIError.transport(URLError(.timedOut)),
        APIError.transport(URLError(.notConnectedToInternet)),
        APIError.transport(URLError(.networkConnectionLost)),
        APIError.http(status: 500),
        APIError.decoding,
        APIError.cancelled
    ])
    func nonEmpty(error: APIError) {
        #expect(!error.userMessage.isEmpty)
    }

    @Test("notConnectedToInternet → ключ no_connection")
    func noConnectionMapping() {
        let message = APIError.transport(URLError(.notConnectedToInternet)).userMessage
        #expect(message == String(localized: "error.no_connection"))
    }

    @Test("networkConnectionLost → ключ no_connection")
    func connectionLostMapping() {
        let message = APIError.transport(URLError(.networkConnectionLost)).userMessage
        #expect(message == String(localized: "error.no_connection"))
    }

    @Test("Другой transport → ключ network")
    func genericTransport() {
        let message = APIError.transport(URLError(.timedOut)).userMessage
        #expect(message == String(localized: "error.network"))
    }

    @Test("HTTP status подставляется в сообщение")
    func httpStatusInserted() {
        let message = APIError.http(status: 404).userMessage
        #expect(message.contains("404"))
    }

    @Test("badURL → ключ bad_url")
    func badURLMapping() {
        #expect(APIError.badURL.userMessage == String(localized: "error.bad_url"))
    }

    @Test("decoding → ключ decoding")
    func decodingMapping() {
        #expect(APIError.decoding.userMessage == String(localized: "error.decoding"))
    }

    @Test("cancelled → ключ cancelled")
    func cancelledMapping() {
        #expect(APIError.cancelled.userMessage == String(localized: "error.cancelled"))
    }
}
