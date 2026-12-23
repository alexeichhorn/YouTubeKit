//
//  URLSessionDelegates.swift
//  YouTubeKit
//
//  Created by Alexander Eichhorn on 29.08.23.
//

import Foundation

extension URLSession {

    /// Runs an operation with a temporary session and invalidates it when the operation finishes.
    ///
    /// Outstanding tasks are allowed to complete before the session releases its delegate.
    @available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
    static func withTemporarySession<T>(
        configuration: URLSessionConfiguration = .default,
        delegate: URLSessionDelegate,
        delegateQueue: OperationQueue? = nil,
        operation: (URLSession) async throws -> T
    ) async rethrows -> T {
        let session = URLSession(configuration: configuration, delegate: delegate, delegateQueue: delegateQueue)
        defer {
            session.finishTasksAndInvalidate()
        }
        return try await operation(session)
    }

}

final class ConfigurableURLSessionDelegate: NSObject, URLSessionTaskDelegate {
    
    let allowsRedirects: Bool
    let applyCookiesOnRedirect: Bool
    let saveIntermediateResponses: Bool
    
#if swift(>=5.10)
    nonisolated(unsafe) var intermediateResponses = [HTTPURLResponse]()
#else
    var intermediateResponses = [HTTPURLResponse]()
#endif
    
    init(allowsRedirect: Bool, applyCookiesOnRedirect: Bool, saveIntermediateResponses: Bool) {
        self.allowsRedirects = allowsRedirect
        self.applyCookiesOnRedirect = applyCookiesOnRedirect
        self.saveIntermediateResponses = saveIntermediateResponses
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        if !allowsRedirects {
            completionHandler(nil)
            return
        }
        
        if saveIntermediateResponses {
            intermediateResponses.append(response)
        }
        
        var modifiedRequest = request
        
        if applyCookiesOnRedirect, let responseURL = response.url {
            var headers = [String: String]()
            for (key, value) in response.allHeaderFields {
                guard let key = key as? String, let value = value as? String else { continue }
                headers[key] = value
            }
            let oldCookies = HTTPCookie.cookies(withResponseHeaderFields: request.allHTTPHeaderFields ?? [:], for: request.url ?? responseURL)
            let cookies = HTTPCookie.cookies(withResponseHeaderFields: headers, for: responseURL)
            let combinedCookies = oldCookies + cookies
            
            for (key, value) in HTTPCookie.requestHeaderFields(with: combinedCookies) {
                modifiedRequest.setValue(value, forHTTPHeaderField: key)
            }
        }
        
        completionHandler(modifiedRequest)
    }
    
}
