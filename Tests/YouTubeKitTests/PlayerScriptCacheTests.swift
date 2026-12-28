import XCTest
@testable import YouTubeKit

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
final class PlayerScriptCacheTests: XCTestCase {
    func testLateInvalidationCannotEvictNewerEntryAtSameURL() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let older = await cache.store(Data("old".utf8), for: url)
        let newer = await cache.store(Data("new".utf8), for: url)
        await cache.invalidate(older)
        let kept = await cache.entry(for: url)
        XCTAssertEqual(kept, newer)
        await cache.invalidate(newer)
        let removed = await cache.entry(for: url)
        XCTAssertNil(removed)
    }

    func testInvalidatingDuplicateContentRemovesBothCopies() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let first = await cache.store(Data("same".utf8), for: url)
        _ = await cache.store(Data("same".utf8), for: url)
        await cache.invalidate(first)
        let remaining = await cache.entry(for: url)
        XCTAssertNil(remaining)
    }

    func testRetryReusesConcurrentRefreshWithoutNetwork() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let failed = await cache.store(Data("old".utf8), for: url)
        let refreshed = await cache.store(Data("fresh".utf8), for: url)

        let result = try await cache.load(for: url, replacing: failed) {
            throw URLError(.notConnectedToInternet)
        }
        XCTAssertEqual(result, refreshed)
    }

    func testRetryFetchesWhenIdenticalContentsWereStoredAgain() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let failed = await cache.store(Data("old".utf8), for: url)
        _ = await cache.store(Data("old".utf8), for: url)

        let result = try await cache.load(for: url, replacing: failed) { Data("new".utf8) }
        XCTAssertEqual(result.source, "new")
        let cached = await cache.entry(for: url)
        XCTAssertEqual(cached, result)
    }

    func testRetryCannotReuseARefreshForAnotherURL() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let failed = await cache.store(Data("old".utf8), for: url)
        _ = await cache.store(Data("other".utf8), for: url.appendingPathComponent("other"))

        let result = try await cache.load(for: url, replacing: failed) { Data("new".utf8) }
        XCTAssertEqual(result.url, url)
        XCTAssertEqual(result.source, "new")
    }

    func testUnusableResponseLeavesTheLastValidEntryAlone() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let original = await cache.store(Data("existing".utf8), for: url)
        for data in [Data(), Data([0xff])] {
            let result = await cache.store(data, for: url)
            XCTAssertEqual(result.source, "")
            let kept = await cache.entry(for: url)
            XCTAssertEqual(kept, original)
        }
    }

    func testConcurrentReadersNeverSeeAnotherURLsSource() async throws {
        let cache = PlayerScriptCache()
        let root = try XCTUnwrap(URL(string: "https://example.com/"))
        await withTaskGroup(of: Bool.self) { group in
            for index in 0..<64 {
                group.addTask {
                    let url = root.appendingPathComponent(String(index))
                    let entry = await cache.store(Data(String(index).utf8), for: url)
                    let read = await cache.entry(for: url)
                    await cache.invalidate(entry)
                    return read == nil || read == entry
                }
            }
            for await valid in group { XCTAssertTrue(valid) }
        }
    }
}
