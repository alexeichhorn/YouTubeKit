import XCTest
@testable import YouTubeKit

final class HTTPStatusTests: XCTestCase {
    private func response(_ code: Int) throws -> HTTPURLResponse {
        let url = try XCTUnwrap(URL(string: "https://example.com/test?value=private"))
        return try XCTUnwrap(HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil))
    }

    func testAcceptsSuccessfulResponses() throws {
        for code in [200, 204, 206, 299] {
            try HTTPStatusError.validate(response(code))
        }
    }

    func testRejectsHTTPFailuresWithoutExposingTheURL() throws {
        for code in [300, 403, 404, 429, 503] {
            let http = try response(code)
            XCTAssertThrowsError(try HTTPStatusError.validate(http)) { error in
                XCTAssertEqual((error as? HTTPStatusError)?.statusCode, code)
                XCTAssertFalse(error.localizedDescription.contains("private"))
            }
        }
    }

    func testRejectsNonHTTPResponses() throws {
        let url = try XCTUnwrap(URL(string: "https://example.com/"))
        let response = URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil)
        XCTAssertThrowsError(try HTTPStatusError.validate(response)) { error in
            XCTAssertEqual((error as? URLError)?.code, .badServerResponse)
        }
    }
}
