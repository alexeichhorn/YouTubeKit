import XCTest
@testable import YouTubeKit

@available(iOS 15.0, watchOS 8.0, tvOS 15.0, macOS 12.0, *)
final class RequestCancellationTests: XCTestCase {
    func testCancellationReachesRunningChildren() async {
        let started = expectation(description: "Both requests started")
        started.expectedFulfillmentCount = 2
        let cancelled = expectation(description: "Both requests cancelled")
        cancelled.expectedFulfillmentCount = 2
        let pending = [AsyncStream<Void>.makeStream(), AsyncStream<Void>.makeStream()]
        let task = Task {
            try await [0, 1].concurrentMap { value in
                var iterator = pending[value].stream.makeAsyncIterator()
                started.fulfill()
                _ = await iterator.next()
                if Task.isCancelled { cancelled.fulfill() }
                return value
            }
        }
        await fulfillment(of: [started], timeout: 2)
        task.cancel()
        await fulfillment(of: [cancelled], timeout: 2)
        for request in pending { request.continuation.finish() }
        do {
            _ = try await task.value
            XCTFail("Expected cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }

    func testCancellationDoesNotTryAnotherMethod() async {
        var attempts = [Int]()
        do {
            let _: Int = try await Task.retry(with: [1, 2]) { method in
                attempts.append(method)
                throw CancellationError()
            }
            XCTFail("Expected cancellation")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
        XCTAssertEqual(attempts, [1])
    }

    func testOrdinaryFailuresStillAllowFallback() async throws {
        let value = try await Task.retry(with: [1, 2]) { method in
            if method == 1 { throw URLError(.badServerResponse) }
            return method
        }
        XCTAssertEqual(value, 2)
    }

    func testConcurrentMapPreservesClientPriority() async throws {
        let values = try await [3, 1, 2].concurrentMap { $0 }
        XCTAssertEqual(values, [3, 1, 2])
    }
}
