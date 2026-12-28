import XCTest
@testable import YouTubeKit

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
final class PlayerScriptCacheTests: XCTestCase {
    private func confirm(_ source: String, for url: URL, in cache: PlayerScriptCache) async -> PlayerScriptCache.Entry {
        let entry = PlayerScriptCache.Entry(url: url, data: Data(source.utf8))
        await cache.confirm(entry)
        return entry
    }

    func testLateInvalidationCannotEvictNewerEntryAtSameURL() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let older = await confirm("old", for: url, in: cache)
        let newer = await confirm("new", for: url, in: cache)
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
        let first = await confirm("same", for: url, in: cache)
        _ = await confirm("same", for: url, in: cache)
        await cache.invalidate(first)
        let remaining = await cache.entry(for: url)
        XCTAssertNil(remaining)
    }

    func testRetryReusesConcurrentRefreshWithoutNetwork() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let failed = await confirm("old", for: url, in: cache)
        let refreshed = await confirm("fresh", for: url, in: cache)

        let result = try await cache.load(for: url, replacing: failed) {
            throw URLError(.notConnectedToInternet)
        }
        XCTAssertEqual(result, refreshed)
    }

    func testRetryFetchesWhenIdenticalContentsWereStoredAgain() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let failed = await confirm("old", for: url, in: cache)
        _ = await confirm("old", for: url, in: cache)

        let result = try await cache.load(for: url, replacing: failed) { Data("new".utf8) }
        XCTAssertEqual(result.source, "new")
        await cache.confirm(result)
        let cached = await cache.entry(for: url)
        XCTAssertEqual(cached, result)
    }

    func testRetryIgnoresASecondUnconfirmedResponse() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let first = try await cache.load(for: url, replacing: nil) { Data("bad".utf8) }
        let second = try await cache.load(for: url, replacing: nil) { Data("<html>error</html>".utf8) }
        XCTAssertNotEqual(first, second)
        let retry = try await cache.load(for: url, replacing: first) { Data("recovered".utf8) }
        XCTAssertEqual(retry.source, "recovered")
        await cache.confirm(retry)
        let next = try await cache.load(for: url, replacing: second) { throw URLError(.timedOut) }
        XCTAssertEqual(next, retry)
    }

    func testRetryCannotReuseARefreshForAnotherURL() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let failed = await confirm("old", for: url, in: cache)
        _ = await confirm("other", for: url.appendingPathComponent("other"), in: cache)

        let result = try await cache.load(for: url, replacing: failed) { Data("new".utf8) }
        XCTAssertEqual(result.url, url)
        XCTAssertEqual(result.source, "new")
    }

    func testUnusableResponseLeavesTheLastValidEntryAlone() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let original = await confirm("existing", for: url, in: cache)
        for data in [Data(), Data([0xff])] {
            let result = PlayerScriptCache.Entry(url: url, data: data)
            await cache.confirm(result)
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
                    let entry = PlayerScriptCache.Entry(url: url, data: Data(String(index).utf8))
                    await cache.confirm(entry)
                    let read = await cache.entry(for: url)
                    await cache.invalidate(entry)
                    return read == nil || read == entry
                }
            }
            for await valid in group { XCTAssertTrue(valid) }
        }
    }
}
