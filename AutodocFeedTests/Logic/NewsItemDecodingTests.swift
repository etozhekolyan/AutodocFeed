import Foundation
import Testing
@testable import AutodocFeed

@Suite("NewsItem decoding")
struct NewsItemDecodingTests {

    private func decode(_ json: String) throws -> NewsItem {
        try JSONDecoder.newsDecoder.decode(NewsItem.self, from: Data(json.utf8))
    }

    @Test("Валидный JSON с ISO датой")
    func validISO() throws {
        let json = """
        {
          "id": 1,
          "title": "T",
          "description": "D",
          "publishedDate": "2024-03-15T12:30:45Z",
          "url": "/news/1",
          "fullUrl": "https://example.com/news/1",
          "titleImageUrl": "https://example.com/img.png",
          "categoryType": "Автоновости"
        }
        """
        let item = try decode(json)
        #expect(item.id == 1)
        #expect(item.title == "T")
        #expect(item.titleImageUrl?.absoluteString == "https://example.com/img.png")
    }

    @Test("Валидный JSON с naive датой")
    func validNaive() throws {
        let json = """
        {
          "id": 2,
          "title": "T",
          "description": "D",
          "publishedDate": "2024-03-15T12:30:45",
          "url": "/news/2",
          "fullUrl": "https://example.com/news/2",
          "titleImageUrl": null,
          "categoryType": "A"
        }
        """
        let item = try decode(json)
        #expect(item.id == 2)
        #expect(item.titleImageUrl == nil)
    }

    @Test("Невалидный fullUrl бросает DecodingError")
    func invalidFullURL() {
        let json = """
        {
          "id": 3,
          "title": "T",
          "description": "D",
          "publishedDate": "2024-03-15T12:30:45Z",
          "url": "/news/3",
          "fullUrl": "not a url at all",
          "titleImageUrl": null,
          "categoryType": "A"
        }
        """
        #expect(throws: DecodingError.self) {
            _ = try self.decode(json)
        }
    }

    @Test("NewsResponse декодируется полностью")
    func newsResponse() throws {
        let data = Data(Fixtures.newsResponseJSON.utf8)
        let response = try JSONDecoder.newsDecoder.decode(NewsResponse.self, from: data)
        #expect(response.news.count == 2)
        #expect(response.totalCount == 234)
        #expect(response.news[1].titleImageUrl == nil)
    }

    @Test("NewsArticleDetail декодируется полностью")
    func articleDetail() throws {
        let data = Data(Fixtures.articleDetailJSON.utf8)
        let detail = try JSONDecoder.newsDecoder.decode(NewsArticleDetail.self, from: data)
        #expect(detail.id == 101)
        #expect(detail.text.contains("<b>HTML</b>"))
    }
}
