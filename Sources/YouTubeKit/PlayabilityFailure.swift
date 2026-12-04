//
//  PlayabilityFailure.swift
//  YouTubeKit
//

import Foundation

enum PlayabilityFailure {
    static func classify(status: String?, messages: [String]) -> YouTubeKitError? {
        switch status?.uppercased() {
        case "AGE_CHECK_REQUIRED", "AGE_VERIFICATION_REQUIRED":
            return .videoAgeRestricted
        default:
            break
        }

        let explanation = messages.joined(separator: " ").lowercased()

        if containsAny(explanation, [
            "age-restricted", "age restricted", "age verification", "age-restricted content",
            "confirm your age", "verify your age", "age gate", "inappropriate for some users",
            "you must be 18", "18 or older", "only available to adults"
        ]) {
            return .videoAgeRestricted
        }

        if containsAny(explanation, ["join this channel", "members-only", "members only"]) {
            return .membersOnly
        }

        if containsAny(explanation, ["private video", "this video is private", "this is a private video"]) {
            return .videoPrivate
        }

        if containsAny(explanation, [
            "not available in your country", "not available in your region",
            "blocked in your country", "uploader has not made this video available in your country"
        ]) {
            return .videoRegionBlocked
        }

        switch status?.uppercased() {
        case "LOGIN_REQUIRED": return .loginRequired
        case "UNPLAYABLE", "ERROR": return .videoUnavailable
        default: return nil
        }
    }

    static func availabilityError(status: String?, messages: [String]) -> YouTubeKitError? {
        let classified = classify(status: status, messages: messages)
        switch classified {
        case .videoPrivate, .membersOnly:
            return classified
        default:
            break
        }

        // Keep generic LOGIN_REQUIRED and UNPLAYABLE responses eligible for alternate clients.
        if status?.uppercased() == "ERROR" {
            return .videoUnavailable
        }
        return nil
    }

    private static func containsAny(_ text: String, _ fragments: [String]) -> Bool {
        fragments.contains { text.contains($0) }
    }
}
