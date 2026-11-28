import UIKit
import Testing
@testable import AutodocFeed

@MainActor
@Suite("HTMLRenderer")
struct HTMLRendererTests {

    @Test("Пустая строка → пустая attributed")
    func empty() {
        let result = HTMLRenderer.attributedString(fromHTML: "")
        #expect(result.length == 0)
    }

    @Test("Plain текст без тегов остаётся читаемым")
    func plainText() {
        let result = HTMLRenderer.attributedString(fromHTML: "Hello world")
        #expect(result.string.contains("Hello world"))
    }

    @Test("<b> добавляет bold trait")
    func boldTrait() {
        let result = HTMLRenderer.attributedString(fromHTML: "Plain <b>Bold</b> tail")
        guard let boldRange = result.string.range(of: "Bold") else {
            Issue.record("не найден фрагмент Bold")
            return
        }
        let nsRange = NSRange(boldRange, in: result.string)
        var hasBold = false
        result.enumerateAttribute(.font, in: nsRange, options: []) { value, _, _ in
            if let font = value as? UIFont, font.fontDescriptor.symbolicTraits.contains(.traitBold) {
                hasBold = true
            }
        }
        #expect(hasBold)
    }

    @Test("<a href> добавляет .link атрибут")
    func linkAttribute() {
        let result = HTMLRenderer.attributedString(fromHTML: "Click <a href=\"https://example.com\">here</a>")
        guard let linkRange = result.string.range(of: "here") else {
            Issue.record("не найден текст here")
            return
        }
        let nsRange = NSRange(linkRange, in: result.string)
        var linkValue: URL?
        result.enumerateAttribute(.link, in: nsRange, options: []) { value, _, _ in
            if let url = value as? URL { linkValue = url }
            if let str = value as? String { linkValue = URL(string: str) }
        }
        #expect(linkValue?.absoluteString == "https://example.com")
    }

    @Test("<img> не попадает в итог")
    func imagesStripped() {
        let result = HTMLRenderer.attributedString(fromHTML: "<img src=\"x.png\">Text")
        var attachments: [Any] = []
        result.enumerateAttribute(.attachment, in: NSRange(location: 0, length: result.length)) { value, _, _ in
            if let v = value { attachments.append(v) }
        }
        #expect(attachments.isEmpty)
        #expect(result.string.contains("Text"))
    }

    @Test("Trailing whitespace обрезается")
    func trailingWhitespaceTrimmed() {
        let result = HTMLRenderer.attributedString(fromHTML: "Hello<br><br><br>")
        let tail = result.string.last
        #expect(tail?.isNewline == false && tail?.isWhitespace == false)
    }

    @Test("Все символы имеют UIFont")
    func fontCoverage() {
        let result = HTMLRenderer.attributedString(fromHTML: "<p>Paragraph</p>")
        var uncovered = false
        result.enumerateAttribute(.font, in: NSRange(location: 0, length: result.length)) { value, _, _ in
            if value == nil { uncovered = true }
        }
        #expect(uncovered == false)
    }

    @Test("Malformed input не падает")
    func malformed() {
        let result = HTMLRenderer.attributedString(fromHTML: "<<<")
        #expect(result.length >= 0)
    }
}
