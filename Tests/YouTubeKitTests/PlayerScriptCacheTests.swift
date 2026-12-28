import XCTest
@testable import YouTubeKit

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
final class PlayerScriptCacheTests: XCTestCase {
    func testLateInvalidationCannotEvictNewerEntryAtSameURL() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let older = PlayerScriptCache.Entry(url: url, source: "old")
        let newer = PlayerScriptCache.Entry(url: url, source: "new")
        await cache.store(older)
        await cache.store(newer)
        await cache.invalidate(older)
        let kept = await cache.entry(for: url)
        XCTAssertTrue(kept === newer)
        await cache.invalidate(newer)
        let removed = await cache.entry(for: url)
        XCTAssertNil(removed)
    }

    func testConcurrentReadersNeverSeeAnotherURLsSource() async throws {
        let cache = PlayerScriptCache()
        let root = try XCTUnwrap(URL(string: "https://example.com/"))
        await withTaskGroup(of: Bool.self) { group in
            for index in 0..<64 {
                group.addTask {
                    let url = root.appendingPathComponent(String(index))
                    let entry = PlayerScriptCache.Entry(url: url, source: String(index))
                    await cache.store(entry)
                    let read = await cache.entry(for: url)
                    await cache.invalidate(entry)
                    return read == nil || read === entry
                }
            }
            for await valid in group { XCTAssertTrue(valid) }
        }
    }
}
