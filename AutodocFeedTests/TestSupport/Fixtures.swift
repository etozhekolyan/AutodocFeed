import Foundation
import UIKit
@testable import AutodocFeed

enum Fixtures {
    static let sampleDate = Date(timeIntervalSince1970: 1_700_000_000)

    static func newsItem(
        id: Int = 1,
        title: String = "Sample title",
        description: String = "Sample description",
        url: String = "/news/\(UUID().uuidString)",
        fullUrl: URL = URL(string: "https://example.com/news/1")!,
        titleImageUrl: URL? = URL(string: "https://example.com/image-1.png"),
        categoryType: String = "Новости"
    ) -> NewsItem {
        NewsItem(
            id: id,
            title: title,
            description: description,
            publishedDate: sampleDate,
            url: url,
            fullUrl: fullUrl,
            titleImageUrl: titleImageUrl,
            categoryType: categoryType
        )
    }

    static func newsResponse(pageSize: Int, totalCount: Int = 100, startingId: Int = 1) -> NewsResponse {
        let items = (0..<pageSize).map { offset in
            newsItem(
                id: startingId + offset,
                title: "Title \(startingId + offset)",
                url: "/news/\(startingId + offset)",
                fullUrl: URL(string: "https://example.com/news/\(startingId + offset)")!
            )
        }
        return NewsResponse(news: items, totalCount: totalCount)
    }

    static let newsResponseJSON: String = """
    {
      "news": [
        {
          "id": 101,
          "title": "Заголовок 101",
          "description": "Описание 101",
          "publishedDate": "2024-03-15T12:30:45",
          "url": "/news/101",
          "fullUrl": "https://example.com/news/101",
          "titleImageUrl": "https://example.com/img/101.png",
          "categoryType": "Автоновости"
        },
        {
          "id": 102,
          "title": "Заголовок 102",
          "description": "Описание 102",
          "publishedDate": "2024-03-16T09:00:00.500",
          "url": "/news/102",
          "fullUrl": "https://example.com/news/102",
          "titleImageUrl": null,
          "categoryType": "Автоновости"
        }
      ],
      "totalCount": 234
    }
    """

    static let articleDetailJSON: String = """
    {
      "id": 101,
      "title": "Заголовок 101",
      "description": "Короткий текст",
      "text": "<p>Длинный <b>HTML</b> текст.</p>",
      "publishedDate": "2024-03-15T12:30:45Z",
      "url": "/news/101",
      "fullUrl": "https://example.com/news/101",
      "titleImageUrl": "https://example.com/img/101.png",
      "categoryType": "Автоновости"
    }
    """

    static func pngData(width: Int = 2, height: Int = 2, color: UIColor = .red) -> Data {
        let size = CGSize(width: width, height: height)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
        return image.pngData() ?? Data()
    }
}
