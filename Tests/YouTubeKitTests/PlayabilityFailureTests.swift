import XCTest
@testable import YouTubeKit

final class PlayabilityFailureTests: XCTestCase {
    func testAgeVerificationIsClassifiedAsAgeRestricted() {
        XCTAssertEqual(PlayabilityFailure.classify(status: "LOGIN_REQUIRED", messages: ["Sign in to confirm your age"]), .videoAgeRestricted)
        XCTAssertEqual(PlayabilityFailure.classify(status: "UNPLAYABLE", messages: ["This video is age-restricted"]), .videoAgeRestricted)
    }

    func testGenericLoginRequiredIsNotMisclassifiedAsAgeRestricted() {
        XCTAssertEqual(PlayabilityFailure.classify(status: "LOGIN_REQUIRED", messages: ["Sign in to continue"]), .loginRequired)
    }

    func testPrivateVideoIsClassifiedSeparately() {
        XCTAssertEqual(PlayabilityFailure.classify(status: "LOGIN_REQUIRED", messages: ["This is a private video"]), .videoPrivate)
    }

    func testMembersOnlyVideoIsClassifiedSeparately() {
        XCTAssertEqual(PlayabilityFailure.classify(status: "UNPLAYABLE", messages: ["Join this channel to get access to members-only content"]), .membersOnly)
    }

    func testRegionRestrictionIsClassifiedSeparately() {
        XCTAssertEqual(PlayabilityFailure.classify(status: "UNPLAYABLE", messages: ["This video is not available in your country"]), .videoRegionBlocked)
    }

    func testUnplayableWithoutSpecificReasonIsUnavailable() {
        XCTAssertEqual(PlayabilityFailure.classify(status: "UNPLAYABLE", messages: []), .videoUnavailable)
    }

    func testPlayableStatusDoesNotProduceAnError() {
        XCTAssertNil(PlayabilityFailure.classify(status: "OK", messages: []))
    }
}
