import XCTest
import Foundation
@testable import YouTubeKit

private final class SessionInvalidationDelegate: NSObject, URLSessionDelegate, @unchecked Sendable {

    private let onInvalidation: @Sendable () -> Void

    init(onInvalidation: @escaping @Sendable () -> Void) {
        self.onInvalidation = onInvalidation
    }

    func urlSession(_ session: URLSession, didBecomeInvalidWithError error: Error?) {
        onInvalidation()
    }

}

final class URLSessionLifecycleTests: XCTestCase {

    func testTemporarySessionIsInvalidatedAfterSuccessfulOperation() async throws {
        let invalidated = expectation(description: "Temporary session invalidated")
        let delegate = SessionInvalidationDelegate {
            invalidated.fulfill()
        }

        let result = await URLSession.withTemporarySession(delegate: delegate) { _ in
            "completed"
        }

        XCTAssertEqual(result, "completed")
        await fulfillment(of: [invalidated], timeout: 1)
    }

    func testTemporarySessionIsInvalidatedWhenOperationThrows() async throws {
        enum ExpectedError: Error {
            case failure
        }

        let invalidated = expectation(description: "Temporary session invalidated")
        let delegate = SessionInvalidationDelegate {
            invalidated.fulfill()
        }

        do {
            let _: Void = try await URLSession.withTemporarySession(delegate: delegate) { _ in
                throw ExpectedError.failure
            }
            XCTFail("Expected operation to throw")
        } catch is ExpectedError {
            // Expected.
        }

        await fulfillment(of: [invalidated], timeout: 1)
    }

}
