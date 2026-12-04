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

    func testGenericLoginRequiredAndUnplayableRemainEligibleForFallback() {
        XCTAssertNil(PlayabilityFailure.availabilityError(status: "LOGIN_REQUIRED", messages: ["Sign in to continue"]))
        XCTAssertNil(PlayabilityFailure.availabilityError(status: "UNPLAYABLE", messages: ["This video is temporarily unavailable"]))
    }

    func testPrivateAndMembersOnlyStillFailAvailabilityCheck() {
        XCTAssertEqual(PlayabilityFailure.availabilityError(status: "LOGIN_REQUIRED", messages: ["This is a private video"]), .videoPrivate)
        XCTAssertEqual(PlayabilityFailure.availabilityError(status: "UNPLAYABLE", messages: ["Join this channel to get access to members-only content"]), .membersOnly)
    }

    func testErrorStatusStillFailsAvailabilityCheck() {
        XCTAssertEqual(PlayabilityFailure.availabilityError(status: "ERROR", messages: []), .videoUnavailable)
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testNestedPlayerErrorTextIsDecoded() throws {
        let json = #"{"playabilityStatus":{"status":"LOGIN_REQUIRED","errorScreen":{"playerErrorMessageRenderer":{"reason":{"simpleText":"Sign in to confirm your age"},"subreason":{"runs":[{"text":"Verify your age to continue"}]}}}}}"#
        let response = try JSONDecoder().decode(InnerTube.VideoInfo.self, from: Data(json.utf8))
        XCTAssertEqual(response.playabilityStatus?.errorScreenMessages, ["Sign in to confirm your age", "Verify your age to continue"])
        XCTAssertEqual(PlayabilityFailure.classify(status: response.playabilityStatus?.status, messages: response.playabilityStatus?.errorScreenMessages ?? []), .videoAgeRestricted)
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testCookieAuthorizationIncludesSupportedSAPISIDVariants() {
        let header = YouTubeSession.authorizationHeader(
            cookieHeader: "SAPISID=primary; __Secure-1PAPISID=one; __Secure-3PAPISID=three",
            origin: "https://www.youtube.com",
            timestamp: 1_700_000_000
        )
        XCTAssertEqual(header, "SAPISIDHASH 1700000000_0483023a5bfb982b022e6fa5bf626ee8040b896c SAPISID1PHASH 1700000000_01ca8712a198105a3f0999f890c24137388b7fff SAPISID3PHASH 1700000000_7f5cf0ef7325a890a89cc0dc432ce24c7bae42dc")
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testSecureThreePartyCookieCanSupplyPrimaryAuthorization() {
        let header = YouTubeSession.authorizationHeader(
            cookieHeader: "__Secure-3PAPISID=three",
            origin: "https://www.youtube.com",
            timestamp: 1_700_000_000
        )
        XCTAssertTrue(header?.hasPrefix("SAPISIDHASH 1700000000_") == true)
        XCTAssertTrue(header?.contains("SAPISID3PHASH 1700000000_") == true)
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testExplicitAgeVerificationStatusesAreClassifiedWithoutMessages() {
        XCTAssertEqual(PlayabilityFailure.classify(status: "AGE_CHECK_REQUIRED", messages: []), .videoAgeRestricted)
        XCTAssertEqual(PlayabilityFailure.classify(status: "AGE_VERIFICATION_REQUIRED", messages: []), .videoAgeRestricted)
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testSessionDisablesSharedCookiesEvenWhenCookieHeaderIsEmpty() throws {
        let session = YouTubeSession(cookieHeader: "   ")
        var request = URLRequest(url: try XCTUnwrap(URL(string: "https://www.youtube.com/youtubei/v1/player")))
        session.apply(to: &request)

        XCTAssertFalse(request.httpShouldHandleCookies)
        XCTAssertNil(request.value(forHTTPHeaderField: "Cookie"))
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func testSessionSelectsGoogleAccountForInnerTubeRequests() throws {
        let session = YouTubeSession(cookieHeader: "SAPISID=primary", authUser: 1)
        var request = URLRequest(url: try XCTUnwrap(URL(string: "https://www.youtube.com/youtubei/v1/player")))
        session.applyAuthorization(to: &request, timestamp: 1_700_000_000)

        XCTAssertEqual(request.value(forHTTPHeaderField: "X-Goog-AuthUser"), "1")
        XCTAssertEqual(request.value(forHTTPHeaderField: "X-Origin"), "https://www.youtube.com")
    }
}
