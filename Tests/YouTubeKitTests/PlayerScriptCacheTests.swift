import XCTest
@testable import YouTubeKit

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
final class PlayerScriptCacheTests: XCTestCase {
    func testLateInvalidationCannotEvictNewerEntryAtSameURL() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let first = await cache.store(Data("old".utf8), for: url)
        let second = await cache.store(Data("new".utf8), for: url)
        let older = try XCTUnwrap(first)
        let newer = try XCTUnwrap(second)
        await cache.invalidate(older)
        let kept = await cache.entry(for: url)
        XCTAssertTrue(kept === newer)
        await cache.invalidate(newer)
        let removed = await cache.entry(for: url)
        XCTAssertNil(removed)
    }

    func testUnusableResponseLeavesTheLastValidEntryAlone() async throws {
        let cache = PlayerScriptCache()
        let url = try XCTUnwrap(URL(string: "https://example.com/player"))
        let original = await cache.store(Data("existing".utf8), for: url)
        XCTAssertNotNil(original)
        for data in [Data(), Data([0xff])] {
            let result = await cache.store(data, for: url)
            XCTAssertNil(result)
            let kept = await cache.entry(for: url)
            XCTAssertTrue(kept === original)
        }
    }

    func testConcurrentReadersNeverSeeAnotherURLsSource() async throws {
        let cache = PlayerScriptCache()
        let root = try XCTUnwrap(URL(string: "https://example.com/"))
        await withTaskGroup(of: Bool.self) { group in
            for index in 0..<64 {
                group.addTask {
                    let url = root.appendingPathComponent(String(index))
                    guard let entry = await cache.store(Data(String(index).utf8), for: url) else { return false }
                    let read = await cache.entry(for: url)
                    await cache.invalidate(entry)
                    return read == nil || read === entry
                }
            }
            for await valid in group { XCTAssertTrue(valid) }
        }
    }
}
