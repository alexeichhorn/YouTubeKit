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

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testRemoteMethodSurvivesWatchPageHTTPFailure() async throws {
        let video = YouTube(videoID: "example", methods: [.remote])
        let eligible = try await video.methodsForStreams { throw HTTPStatusError(statusCode: 503) }
        XCTAssertEqual(eligible, [.remote])
        do {
            _ = try await video.methodsForStreams { throw YouTubeKitError.videoPrivate }
            XCTFail("Explicit availability errors must still propagate")
        } catch {
            XCTAssertEqual(error as? YouTubeKitError, .videoPrivate)
        }
    }

#if canImport(JavaScriptCore)
    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testHTTPFailureNeverEnablesAnUnconfiguredMethod() async throws {
        let local = YouTube(videoID: "example", methods: [.local])
        do {
            _ = try await local.methodsForStreams { throw HTTPStatusError(statusCode: 429) }
            XCTFail("Expected the original HTTP error")
        } catch {
            XCTAssertEqual((error as? HTTPStatusError)?.statusCode, 429)
        }
        let both = YouTube(videoID: "example", methods: [.local, .remote])
        let normal = try await both.methodsForStreams {}
        XCTAssertEqual(normal, [.local, .remote])
        let fallback = try await both.methodsForStreams { throw HTTPStatusError(statusCode: 429) }
        XCTAssertEqual(fallback, [.remote])
    }
#endif
}
