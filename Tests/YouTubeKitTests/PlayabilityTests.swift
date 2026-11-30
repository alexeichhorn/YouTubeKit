//
//  PlayabilityTests.swift
//  YouTubeKit
//
//  Created by Alexander Eichhorn on 12.11.23.
//

import XCTest
@testable import YouTubeKit
import AVFoundation

@available(iOS 15.0, watchOS 8.0, tvOS 15.0, macOS 12.0, *)
final class PlayabilityTests: XCTestCase {
    
    private func checkStreamPlayability(stream: YouTubeKit.Stream) async throws -> Bool {
        try await stream.waitUntilAvailable()
        do {
            let asset = AVAsset(url: stream.url)
            return try await asset.load(.isPlayable)
        } catch {
            return false
        }
    }
    
    func testStandardStreamNativePlayability() async {

        let videoID = "V3dbG9pAi8I"
#if canImport(JavaScriptCore)
        let youtubeLocal = YouTube(videoID: videoID, methods: [.local])
        await XCTAssertLiveContent(youtubeLocal, false)
#endif
        let youtubeRemote = YouTube(videoID: videoID, methods: [.remote])
        await XCTAssertLiveContent(youtubeRemote, false)

        do {
#if canImport(JavaScriptCore)
            let streams = try await youtubeLocal.streams + youtubeRemote.streams
#else
            let streams = try await youtubeRemote.streams
#endif
            XCTAssertHighestResolutionStreamAtLeastHD(streams)
            
            for stream in streams {
                let isPlayable = try await checkStreamPlayability(stream: stream)
                XCTAssertEqual(stream.isNativelyPlayable, isPlayable, "Stream has incorrect playability prediction: \(stream)")
            }
            
        } catch let error {
            XCTFail("did throw error: \(error)")
        }
    }
    
    
    func testHDRStreamNativePlayability() async {

        let videoID = "njX2bu-_Vw4"
#if canImport(JavaScriptCore)
        let youtubeLocal = YouTube(videoID: videoID, methods: [.local])
        await XCTAssertLiveContent(youtubeLocal, false)
#endif
        let youtubeRemote = YouTube(videoID: videoID, methods: [.remote])
        await XCTAssertLiveContent(youtubeRemote, false)

        do {
#if canImport(JavaScriptCore)
            let streams = try await youtubeLocal.streams + youtubeRemote.streams
#else
            let streams = try await youtubeRemote.streams
#endif
            XCTAssertHighestResolutionStreamAtLeastHD(streams)
            
            for stream in streams {
                let isPlayable = try await checkStreamPlayability(stream: stream)
                XCTAssertEqual(stream.isNativelyPlayable, isPlayable, "Stream has incorrect playability prediction: \(stream)")
            }
            
        } catch let error {
            XCTFail("did throw error: \(error)")
        }
    }
    
    
    func testAutoCombinedPlayerItemPlayability() async throws {
        
        let videoID = "Slj4-Sv-YNA"

#if canImport(JavaScriptCore)
        let youtubeLocal = YouTube(videoID: videoID, methods: [.local])
        await XCTAssertLiveContent(youtubeLocal, false)
        let localPlayerItem = try await youtubeLocal.playerItem()
        let localIsPlayable = try await localPlayerItem.asset.load(.isPlayable)

        XCTAssert(localIsPlayable, "Local player item should be playable")
#endif

        let youtubeRemote = YouTube(videoID: videoID, methods: [.remote])
        await XCTAssertLiveContent(youtubeRemote, false)
        let remotePlayerItem = try await youtubeRemote.playerItem()
        let remoteIsPlayable = try await remotePlayerItem.asset.load(.isPlayable)

        XCTAssert(remoteIsPlayable, "Remote player item should be playable")
    }
    
}
