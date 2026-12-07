import XCTest
@testable import YouTubeKit

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
final class JSONExtractionTests: XCTestCase {
    func testCombiningMarkAfterOpeningQuoteDoesNotConsumeFollowingScript() throws {
        // Real failing video 3zR_oU1C94Q has a standalone Kayah Li tone mark after an opening quote.
        let json = #"{"tags":["꤬"],"playabilityStatus":{"status":"OK"}}"#
        let html = "var ytInitialPlayerResponse = " + json + ";var following = {\"unrelated\":true};"
        let start = try XCTUnwrap(html.firstIndex(of: "{"))
        XCTAssertEqual(try Extraction.findObjectFromStartpoint(html: html, startPoint: start), json)
        let response = try Extraction.initialPlayerResponse(watchHTML: html)
        XCTAssertEqual(response.playabilityStatus?.status, .ok)
    }

    func testNestedArraysEscapesAndUnicode() throws {
        let json = #"{"items":[{"text":"escaped \" } ] \\ and 😀","path":"C:\\","odd":"\\\"still }"}],"text":"é"}"#
        let html = "😀 prefix " + json + "\u{A92C};not JSON"
        let start = try XCTUnwrap(html.firstIndex(of: "{"))
        XCTAssertEqual(try Extraction.findObjectFromStartpoint(html: html, startPoint: start), json)
    }

    func testRejectsIncompleteOrMismatchedJSON() {
        for json in ["", "not json", "}", "{", "[}", #"{"text":"unfinished"#, #"{"text":"trailing\"#] {
            XCTAssertThrowsError(try Extraction.findObjectFromStartpoint(html: json, startPoint: json.startIndex))
        }
    }
}
