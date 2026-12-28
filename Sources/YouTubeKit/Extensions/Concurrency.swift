//
//  Concurrency.swift
//  YouTubeKit
//
//  Created by Alexander Eichhorn on 13.12.23.
//

import Foundation

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
extension Sequence where Element: Sendable {
    /// Child requests share the caller's lifetime. Preserve the original client
    /// priority even when a lower-priority response arrives first.
    func concurrentMap<T: Sendable>(_ transform: @escaping @Sendable (Element) async -> T) async throws -> [T] {
        try await withThrowingTaskGroup(of: (Int, T).self) { group in
            for (index, element) in enumerated() {
                try Task.checkCancellation()
                group.addTask {
                    try Task.checkCancellation()
                    return (index, await transform(element))
                }
            }
            var responses = [(Int, T)]()
            for try await response in group {
                try Task.checkCancellation()
                responses.append(response)
            }
            try Task.checkCancellation()
            return responses.sorted { $0.0 < $1.0 }.map { $0.1 }
        }
    }
}
