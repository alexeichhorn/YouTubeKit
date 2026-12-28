import XCTest
@testable import YouTubeKit

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
final class StreamDurationTests: XCTestCase {
    private func stream(milliseconds: String?) throws -> YouTubeKit.Stream {
        var fields: [String: Any] = [
            "itag": 140,
            "url": "https://example.com/audio",
            "mimeType": "audio/mp4; codecs=\"mp4a.40.2\""
        ]
        fields["approxDurationMs"] = milliseconds
        let data = try JSONSerialization.data(withJSONObject: fields)
        let format = try JSONDecoder().decode(InnerTube.StreamingData.Format.self, from: data)
        return try Stream(format: format, availableAt: Date())
    }

    func testDurationUsesSecondsAndRetainsMilliseconds() throws {
        XCTAssertEqual(try stream(milliseconds: "65125").approximateDuration, 65.125)
    }

    func testMissingOrInvalidDurationDoesNotDiscardStream() throws {
        for value in [nil, "", "0", "-1", "nan", "9223372036854775808"] {
            XCTAssertNil(try stream(milliseconds: value).approximateDuration)
        }
    }

    func testRemoteStreamWithoutDuration() throws {
        let data = Data(#"{"url":"https://example.com/audio","itag":140,"ext":"m4a","audioCodec":"mp4a.40.2"}"#.utf8)
        let remote = try JSONDecoder().decode(RemoteStream.self, from: data)
        XCTAssertNil(try Stream(remoteStream: remote).approximateDuration)
    }
}
