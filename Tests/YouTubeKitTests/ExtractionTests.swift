//
//  ExtractionTests.swift
//  YouTubeKit
//
//  Created by Alexander Eichhorn on 04.09.21.
//

import XCTest
@testable import YouTubeKit

@available(iOS 15.0, watchOS 8.0, tvOS 15.0, macOS 12.0, *)
final class ExtractionTests: XCTestCase {
    
    func testExtractVideoID() {
        let url = "https://www.youtube.com/watch?v=2lAe1cqCOXo"
        let videoID = Extraction.extractVideoID(from: url)
        XCTAssertEqual(videoID, "2lAe1cqCOXo")
    }

    func testDescramblerExcludesDRMFormatsBeforeMergingClients() throws {
        let json = #"""
        [
            {
                "formats": [
                    {"itag": 18, "mimeType": "video/mp4", "url": "https://example.com/protected-video", "drmFamilies": ["WIDEVINE"]}
                ],
                "adaptiveFormats": [
                    {"itag": 140, "mimeType": "audio/mp4", "url": "https://example.com/protected-audio", "drmFamilies": ["WIDEVINE"]}
                ]
            },
            {
                "formats": [
                    {"itag": 18, "mimeType": "video/mp4", "url": "https://example.com/clear-video"}
                ],
                "adaptiveFormats": [
                    {"itag": 140, "mimeType": "audio/mp4", "url": "https://example.com/clear-audio", "drmFamilies": []}
                ]
            }
        ]
        """#
        let responses = try JSONDecoder().decode([InnerTube.StreamingData].self, from: Data(json.utf8))
        let formats = responses.flatMap { Extraction.applyDescrambler(streamData: $0) }
        XCTAssertEqual(formats.map(\.itag), [18, 140])
        XCTAssertEqual(formats.compactMap(\.url), ["https://example.com/clear-video", "https://example.com/clear-audio"])
    }

    func testPrerollWaitDurationReadsAdsAndIgnoresUnexpectedAdFormats() throws {
        let json = #"""
        [
            {
                "adPlacements": [
                    {"adPlacementRenderer": {"config": {"adPlacementConfig": {"kind": "AD_PLACEMENT_KIND_START"}}, "renderer": {"instreamVideoAdRenderer": {"skipOffsetMilliseconds": 5000, "playerVars": "length_seconds=15"}}}},
                    {"adPlacementRenderer": {"config": {"adPlacementConfig": {"kind": "AD_PLACEMENT_KIND_END"}}, "renderer": {"adBreakServiceRenderer": {}}}},
                    {"unknownPlacementRenderer": {}},
                    {"adPlacementRenderer": {"config": {"adPlacementConfig": {"kind": "AD_PLACEMENT_KIND_START"}}, "renderer": {"linearAdSequenceRenderer": {"linearAds": [{"instreamVideoAdRenderer": {"skipOffsetMilliseconds": 2000}}, {"instreamVideoAdRenderer": {"playerVars": "length_seconds=3"}}]}}}}
                ],
                "adSlots": [
                    {"adSlotRenderer": {"adSlotMetadata": {"triggerEvent": "SLOT_TRIGGER_EVENT_BEFORE_CONTENT"}, "fulfillmentContent": {"fulfilledLayout": {"playerBytesAdLayoutRenderer": {"renderingContent": {"instreamVideoAdRenderer": {"playerVars": "foo=bar&length_seconds=6"}}}}}}},
                    {"adSlotRenderer": {"adSlotMetadata": {"triggerEvent": "SLOT_TRIGGER_EVENT_LAYOUT_ID_ENTERED"}}}
                ]
            },
            {
                "videoDetails": {"videoId": "abc", "thumbnail": {"thumbnails": []}},
                "adSlots": "unexpected"
            }
        ]
        """#
        let videoInfos = try JSONDecoder().decode([InnerTube.VideoInfo].self, from: Data(json.utf8))
        XCTAssertEqual(videoInfos.map(\.prerollWaitDuration), [16, 0])
        XCTAssertEqual(videoInfos[1].videoDetails?.videoId, "abc")
    }

    func testPlayabilityStatusReadsInterstitialErrors() throws {
        let cases: [(String, Extraction.InitialPlayerResponse.PlayabilityStatus.Status, [String])] = [
            (#"{"status":"LOGIN_REQUIRED","errorScreen":{"playerInterstitialRenderer":{"content":{"interstitialViewModel":{"title":{"content":"Private video"},"description":{"content":"Please sign in."}}}}}}"#, .loginRequired, ["Private video", "Please sign in."]),
            (#"{"status":"LOGIN_REQUIRED","reason":"Private video","messages":["This is a private video."]}"#, .loginRequired, ["Private video", "This is a private video."]),
            (#"{"status":"ERROR"}"#, .error, [])
        ]
        for (playabilityStatus, expectedStatus, expectedMessages) in cases {
            let html = "var ytInitialPlayerResponse = {\"playabilityStatus\":\(playabilityStatus)};"
            let (status, messages) = try Extraction.playabilityStatus(watchHTML: html)
            XCTAssertEqual(status, expectedStatus)
            XCTAssertEqual(messages, expectedMessages)
        }
    }

    func testJSURLUsesExtractedPlayerIDWithTVVariant() throws {
        let html = #"ytcfg.set({"STS":20515});var ytInitialPlayerResponse = {};var ytplayer = {"config":{"assets":{"js":"/s/player/6c5cb4f4/player_ias.vflset/en_US/base.js"}}};"#
        let jsURL = try Extraction.jsURL(html: html)
        XCTAssertEqual(jsURL, "https://youtube.com/s/player/6c5cb4f4/tv-player-ias.vflset/tv-player-ias.js")
    }

    func testJSURLKeepsCompatiblePlayerVariants() throws {
        let html = #"ytcfg.set({"STS":20802001,"PLAYER_JS_URL":"/s/player/e03ac44d/player_es6_tcl.vflset/de_DE/base.js"});"#
        XCTAssertEqual(try Extraction.jsURL(html: html), "https://youtube.com/s/player/e03ac44d/player_ias_tcl.vflset/en_US/base.js")

        let specialPlayer = #"<script src="/s/player/75013312/tv-player-es6-tcl.vflset/tv-player-es6-tcl.js"></script>"#
        XCTAssertEqual(try Extraction.jsURL(html: specialPlayer), "https://youtube.com/s/player/75013312/tv-player-ias-tcl.vflset/tv-player-ias-tcl.js")

        let zeroTimestamp = #"ytcfg.set({"STS":0,"PLAYER_JS_URL":"/s/player/e03ac44d/player_ias.vflset/en_US/base.js"});"#
        XCTAssertEqual(try Extraction.jsURL(html: zeroTimestamp), "https://youtube.com/s/player/e03ac44d/tv-player-ias.vflset/tv-player-ias.js")

        let unknownSuffix = #"ytcfg.set({"STS":20802002,"PLAYER_JS_URL":"/s/player/e03ac44d/player_ias_tcl.vflset/de_DE/new.js"});"#
        XCTAssertEqual(try Extraction.jsURL(html: unknownSuffix), "https://youtube.com/s/player/e03ac44d/player_ias_tcl.vflset/de_DE/new.js")
    }

    func testSignatureTimestampUsesExtractedValue() throws {
        let js = "signatureTimestamp:20515"
        let signatureTimestamp = Extraction.extractSignatureTimestamp(fromJS: js)
        XCTAssertEqual(signatureTimestamp, 20515)
    }

    func testSignatureTimestampKeepsAllEightDigits() throws {
        // `tcl` player variants use 8-digit timestamps
        let js = "signatureTimestamp:20777001"
        let signatureTimestamp = Extraction.extractSignatureTimestamp(fromJS: js)
        XCTAssertEqual(signatureTimestamp, 20777001)
    }

    func testSignatureTimestampReturnsNilWhenMissing() throws {
        let js = "const player = {}"
        let signatureTimestamp = Extraction.extractSignatureTimestamp(fromJS: js)
        XCTAssertNil(signatureTimestamp)
    }

    func testExtractYtCfgParsesEmbeddedEncryptedHostFlags() throws {
        let html = #"ytcfg.set({"VISITOR_DATA":"visitor","WEB_PLAYER_CONTEXT_CONFIGS":{"WEB_PLAYER_CONTEXT_CONFIG_ID_EMBEDDED_PLAYER":{"encryptedHostFlags":"test-flags"}}});"#
        let ytcfg = try Extraction.extractYtCfg(from: html)
        XCTAssertEqual(ytcfg.embeddedPlayerEncryptedHostFlags, "test-flags")
    }
    

    func testFilterOutDubbedAudioUsesXTagsBeforeDisplayName() throws {
        let json = #"""
        [
            {"itag": 140, "mimeType": "audio/mp4", "url": "https://example.com/a?xtags=acont%3Ddubbed%3Alang%3Dhi", "audioTrack": {"displayName": "हिन्दी", "id": "hi.4", "audioIsDefault": true}},
            {"itag": 140, "mimeType": "audio/mp4", "url": "https://example.com/b?xtags=acont%3Doriginal%3Alang%3Den-US", "audioTrack": {"displayName": "अंग्रेज़ी (अमेरिका) मूल", "id": "en-US.4", "audioIsDefault": false}},
            {"itag": 140, "mimeType": "audio/mp4", "url": "https://example.com/c?xtags=acont%3Ddubbed-auto%3Alang%3Dde", "audioTrack": {"displayName": "German original", "id": "de.3", "audioIsDefault": false}},
            {"itag": 251, "mimeType": "audio/webm", "url": "https://example.com/d", "audioTrack": {"displayName": "English (US) original", "id": "en-US.4", "audioIsDefault": true}},
            {"itag": 251, "mimeType": "audio/webm", "url": "https://example.com/e", "audioTrack": {"displayName": "Spanish", "id": "es.3", "audioIsDefault": false}},
            {"itag": 18, "mimeType": "video/mp4", "url": "https://example.com/f"}
        ]
        """#
        let formats = try JSONDecoder().decode([InnerTube.StreamingData.Format].self, from: Data(json.utf8))
        let kept = Extraction.filterOutDubbedAudio(streamManifest: formats).compactMap(\.url)
        XCTAssertEqual(kept, ["https://example.com/b?xtags=acont%3Doriginal%3Alang%3Den-US", "https://example.com/d", "https://example.com/f"])
    }

    func testAudioContentReadsXTags() {
        XCTAssertEqual(Extraction.audioContent(ofStreamURL: "https://x.googlevideo.com/videoplayback?itag=140&xtags=acont%3Doriginal%3Adrc%3D1%3Alang%3Den-US"), "original")
        XCTAssertEqual(Extraction.audioContent(ofStreamURL: "https://x.googlevideo.com/videoplayback?xtags=lang%3Dhi%3Aacont%3Ddubbed-auto"), "dubbed-auto")
        XCTAssertNil(Extraction.audioContent(ofStreamURL: "https://x.googlevideo.com/videoplayback?itag=18"))
        XCTAssertNil(Extraction.audioContent(ofStreamURL: nil))
    }
}
