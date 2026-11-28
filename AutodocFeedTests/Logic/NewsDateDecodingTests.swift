import Foundation
import Testing
@testable import AutodocFeed

@Suite("NewsDateDecoding")
struct NewsDateDecodingTests {

    private func decode(_ raw: String) throws -> Date {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = NewsDateDecoding.strategy
        let json = "\"\(raw)\"".data(using: .utf8)!
        return try decoder.decode(Date.self, from: json)
    }

    private func utcComponents(of date: Date) -> DateComponents {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
    }

    @Test("naive формат без зоны парсится как UTC")
    func naive() throws {
        let date = try decode("2024-03-15T12:30:45")
        let c = utcComponents(of: date)
        #expect(c.year == 2024 && c.month == 3 && c.day == 15)
        #expect(c.hour == 12 && c.minute == 30 && c.second == 45)
    }

    @Test("naive с миллисекундами")
    func naiveFractional() throws {
        let date = try decode("2024-03-16T09:00:00.500")
        let c = utcComponents(of: date)
        #expect(c.year == 2024 && c.month == 3 && c.day == 16)
        #expect(c.hour == 9 && c.minute == 0 && c.second == 0)
    }

    @Test("ISO с Z")
    func iso() throws {
        let date = try decode("2024-03-15T12:30:45Z")
        let c = utcComponents(of: date)
        #expect(c.year == 2024 && c.hour == 12 && c.minute == 30)
    }

    @Test("ISO fractional с Z")
    func isoFractional() throws {
        let date = try decode("2024-03-15T12:30:45.123Z")
        let c = utcComponents(of: date)
        #expect(c.hour == 12 && c.minute == 30 && c.second == 45)
    }

    @Test("Невалидная строка бросает DecodingError")
    func invalidThrows() {
        #expect(throws: DecodingError.self) {
            _ = try self.decode("not-a-date")
        }
    }

    @Test("Пустая строка бросает DecodingError")
    func emptyThrows() {
        #expect(throws: DecodingError.self) {
            _ = try self.decode("")
        }
    }
}
