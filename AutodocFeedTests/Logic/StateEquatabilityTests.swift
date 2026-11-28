import Foundation
import Testing
@testable import AutodocFeed

@Suite("State equatability")
struct StateEquatabilityTests {

    @Test("NewsListState одинаковые кейсы равны")
    func newsListEqual() {
        #expect(NewsListState.idle == .idle)
        #expect(NewsListState.loading == .loading)
        #expect(NewsListState.loaded == .loaded)
        #expect(NewsListState.empty == .empty)
        #expect(NewsListState.error("x") == .error("x"))
    }

    @Test("NewsListState разные error сообщения — разные")
    func newsListErrorDiffers() {
        #expect(NewsListState.error("a") != .error("b"))
    }

    @Test("NewsListState разные кейсы не равны")
    func newsListCasesDiffer() {
        #expect(NewsListState.idle != .loading)
        #expect(NewsListState.loaded != .empty)
        #expect(NewsListState.loading != .error(""))
    }

    @Test("NewsDetailState: loading == loading")
    func detailLoadingEqual() {
        #expect(NewsDetailState.loading == .loading)
    }

    @Test("NewsDetailState: loaded по содержимому")
    func detailLoadedByContent() {
        let a = NewsDetailState.loaded(NSAttributedString(string: "x"))
        let b = NewsDetailState.loaded(NSAttributedString(string: "x"))
        let c = NewsDetailState.loaded(NSAttributedString(string: "y"))
        #expect(a == b)
        #expect(a != c)
    }

    @Test("NewsDetailState: error по сообщению")
    func detailErrorBy() {
        #expect(NewsDetailState.error("a") == .error("a"))
        #expect(NewsDetailState.error("a") != .error("b"))
    }

    @Test("NewsDetailState: разные кейсы не равны")
    func detailCasesDiffer() {
        #expect(NewsDetailState.loading != .loaded(NSAttributedString(string: "x")))
        #expect(NewsDetailState.loaded(NSAttributedString(string: "x")) != .error("x"))
    }
}
