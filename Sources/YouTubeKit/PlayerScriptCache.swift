import Foundation

/// All YouTube instances share one script. Keep the URL and source in the same
/// snapshot so concurrent loads cannot pair a URL with another script's text.
@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
actor PlayerScriptCache {
    struct Entry: Sendable, Equatable {
        let url: URL
        let source: String

        init(url: URL, data: Data) {
            self.url = url
            self.source = String(data: data, encoding: .utf8) ?? ""
        }
    }

    private var current: Entry?

    func entry(for url: URL) -> Entry? {
        current?.url == url ? current : nil
    }

    func load(
        for url: URL,
        replacing rejected: Entry?,
        fetch: @Sendable () async throws -> Data
    ) async throws -> Entry {
        // Another lookup may already have refreshed this URL. Reject only
        // the failed contents and check for a replacement in one actor turn.
        if let rejected { invalidate(rejected) }
        if let cached = entry(for: url) { return cached }
        let data = try await fetch()
        return Entry(url: url, data: data)
    }

    // Responses stay instance-local until they produce streams. In particular,
    // a second failed response must not displace a working script.
    func confirm(_ entry: Entry) {
        guard !entry.source.isEmpty else { return }
        current = entry
    }

    func invalidate(_ entry: Entry) {
        // A different request may already have refreshed this same URL.
        if current == entry { current = nil }
    }
}
