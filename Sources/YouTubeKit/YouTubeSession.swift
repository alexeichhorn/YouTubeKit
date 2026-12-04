//
//  YouTubeSession.swift
//  YouTubeKit
//

import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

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
        guard isYouTubeRequest(request),
              !cookieHeader.isEmpty,
              !cookieHeader.contains("\r"),
              !cookieHeader.contains("\n") else {
            return
        }

        // Prevent URLSession.shared from storing the response's Set-Cookie values globally.
        request.httpShouldHandleCookies = false
        request.setValue(cookieHeader, forHTTPHeaderField: "Cookie")
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    func applyAuthorization(to request: inout URLRequest, timestamp: Int = Int(Date().timeIntervalSince1970.rounded())) {
        guard isYouTubeRequest(request) else { return }
        let origin = "https://www.youtube.com"
        request.setValue(origin, forHTTPHeaderField: "X-Origin")
        if let authorization = Self.authorizationHeader(cookieHeader: cookieHeader, origin: origin, timestamp: timestamp) {
            request.setValue(authorization, forHTTPHeaderField: "Authorization")
        }
    }

    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    static func authorizationHeader(cookieHeader: String, origin: String, timestamp: Int) -> String? {
        #if canImport(CryptoKit)
        var cookies: [String: String] = [:]
        for item in cookieHeader.split(separator: ";") {
            let pair = item.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            guard pair.count == 2 else { continue }
            let name = pair[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let value = pair[1].trimmingCharacters(in: .whitespacesAndNewlines)
            if !name.isEmpty, !value.isEmpty {
                cookies[name] = value
            }
        }

        let primary = cookies["SAPISID"] ?? cookies["__Secure-3PAPISID"]
        let oneParty = cookies["__Secure-1PAPISID"]
        let threeParty = cookies["__Secure-3PAPISID"]
        let entries: [(String, String?)] = [
            ("SAPISIDHASH", primary),
            ("SAPISID1PHASH", oneParty),
            ("SAPISID3PHASH", threeParty)
        ]
        let authorizations = entries.compactMap { scheme, sid -> String? in
            guard let sid else { return nil }
            let input = "\(timestamp) \(sid) \(origin)"
            let digest = Insecure.SHA1.hash(data: Data(input.utf8))
                .map { String(format: "%02x", Int($0)) }
                .joined()
            return "\(scheme) \(timestamp)_\(digest)"
        }
        return authorizations.isEmpty ? nil : authorizations.joined(separator: " ")
        #else
        return nil
        #endif
    }

    private func isYouTubeRequest(_ request: URLRequest) -> Bool {
        guard let host = request.url?.host?.lowercased() else { return false }
        return host == "youtube.com" || host.hasSuffix(".youtube.com")
    }
}
