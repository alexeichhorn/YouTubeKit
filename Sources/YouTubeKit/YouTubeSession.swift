//
//  YouTubeSession.swift
//  YouTubeKit
//

import Foundation

/// Supplies an existing, user-authorized YouTube web session to extraction requests.
///
/// The cookie header is held only by this value and is never persisted or logged by YouTubeKit.
/// Callers are responsible for obtaining cookies from an account that is eligible to view the video.
/// Do not share session cookies or commit them to source control.
public struct YouTubeSession: Sendable {
    private let cookieHeader: String

    /// - Parameter cookieHeader: The Cookie header value exported from the caller's own YouTube session.
    public init(cookieHeader: String) {
        self.cookieHeader = cookieHeader.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func apply(to request: inout URLRequest) {
        guard !cookieHeader.isEmpty,
              !cookieHeader.contains("\r"),
              !cookieHeader.contains("\n"),
              let host = request.url?.host?.lowercased(),
              host == "youtube.com" || host.hasSuffix(".youtube.com") else {
            return
        }
        request.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
    }
}
