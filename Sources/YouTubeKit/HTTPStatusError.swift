import Foundation

/// A completed HTTP request that returned an unsuccessful response.
/// Keep request URLs and response bodies out of error descriptions.
public struct HTTPStatusError: LocalizedError {
    public let statusCode: Int

    public var errorDescription: String? {
        "HTTP \(statusCode) (\(HTTPURLResponse.localizedString(forStatusCode: statusCode)))"
    }

    static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200..<300).contains(http.statusCode) else {
            throw HTTPStatusError(statusCode: http.statusCode)
        }
    }
}
