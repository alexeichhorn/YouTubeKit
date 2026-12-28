import Foundation

/// All YouTube instances share one script. Keep the URL and source in the same
/// snapshot so concurrent loads cannot pair a URL with another script's text.
@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
actor PlayerScriptCache {
    final class Entry: Sendable {
        let url: URL
        let source: String

        init(url: URL, source: String) {
            self.url = url
            self.source = source
        }
    }

    private var current: Entry?

    func entry(for url: URL) -> Entry? {
        current?.url == url ? current : nil
    }

    func store(_ data: Data, for url: URL) -> Entry? {
        guard let source = String(data: data, encoding: .utf8), !source.isEmpty else { return nil }
        let entry = Entry(url: url, source: source)
        current = entry
        return entry
    }

    func invalidate(_ entry: Entry) {
        // A different request may already have refreshed this same URL.
        if current === entry { current = nil }
    }
}
