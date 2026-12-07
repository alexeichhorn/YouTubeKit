//
//  InnerTube.swift
//  YouTubeKit
//
//  Created by Alexander Eichhorn on 05.09.21.
//

import Foundation

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
class InnerTube {
    
    private struct Client {
        let name: String
        let version: String
        let screen: String?
        let apiKey: String
        let internalID: Int
        let userAgent: String?
        var playerParams: String? = nil

        var androidSdkVersion: Int? = nil
        var deviceMake: String? = nil
        var deviceModel: String? = nil
        var osName: String? = nil
        var osVersion: String? = nil
        
        var context: Context {
            let client = Context.ContextClient(clientName: name, clientVersion: version, clientScreen: screen, androidSdkVersion: androidSdkVersion, deviceMake: deviceMake, deviceModel: deviceModel, osName: osName, osVersion: osVersion)
            let thirdParty = screen == "EMBED" ? Context.ThirdParty(embedUrl: "https://www.reddit.com/") : nil
            return Context(client: client, thirdParty: thirdParty)
        }
        
        var headers: [String: String] {
            [
                "User-Agent": userAgent ?? "",
                "X-Youtube-Client-Version": version,
                "X-Youtube-Client-Name": "\(internalID)",
            ].filter { !$0.value.isEmpty }
        }
    }
    
    private struct Context: Encodable {
        let client: ContextClient
        var thirdParty: ThirdParty?

        struct ContextClient: Encodable {
            let clientName: String
            let clientVersion: String
            let clientScreen: String?
            let androidSdkVersion: Int?
            let deviceMake: String?
            let deviceModel: String?
            let osName: String?
            let osVersion: String?
        }

        struct ThirdParty: Encodable {
            let embedUrl: String
        }
    }
    
    // overview of clients: https://github.com/zerodytrash/YouTube-Internal-Clients
    private let defaultClients = [
        ClientType.web: Client(name: "WEB", version: "2.20260708.00.00", screen: nil, apiKey: "AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8", internalID: 1, userAgent: nil),
        ClientType.webSafari: Client(name: "WEB", version: "2.20260114.08.00", screen: nil, apiKey: "AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8", internalID: 1, userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.5 Safari/605.1.15,gzip(gfe)"),
        ClientType.android: Client(name: "ANDROID", version: "20.10.38", screen: nil, apiKey: "AIzaSyA8eiZmM1FaDVjRy-df2KTyQ_vz_yYM39w", internalID: 3, userAgent: "com.google.android.youtube/20.10.38 (Linux; U; Android 11) gzip", playerParams: "CgIQBg==", androidSdkVersion: 30),
        ClientType.androidSdkless: Client(name: "ANDROID", version: "21.02.35", screen: nil, apiKey: "", internalID: 3, userAgent: "com.google.android.youtube/21.02.35 (Linux; U; Android 11) gzip"),
        ClientType.androidMusic: Client(name: "ANDROID_MUSIC", version: "5.16.51", screen: nil, apiKey: "AIzaSyAOghZGza2MQSZkY_zfZ370N-PUdXEo8AI", internalID: 21, userAgent: "com.google.android.apps.youtube.music/5.16.51 (Linux; U; Android 11) gzip", playerParams: "CgIQBg==", androidSdkVersion: 30),
        // yt-dlp rolled this client back because newer versions can yield SABR-only streams.
        ClientType.androidVR: Client(name: "ANDROID_VR", version: "1.65.10", screen: nil, apiKey: "", internalID: 28, userAgent: "com.google.android.apps.youtube.vr.oculus/1.65.10 (Linux; U; Android 12L; eureka-user Build/SQ3A.220605.009.A1) gzip", androidSdkVersion: 32, deviceModel: "Quest 3"),
        ClientType.visionOS: Client(name: "VISIONOS", version: "1.02", screen: nil, apiKey: "", internalID: 101, userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 15_7_3) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Safari/605.1.15", deviceMake: "Apple", deviceModel: "RealityDevice17,1", osName: "visionOS", osVersion: "26.5.23O471"),
        ClientType.webEmbed: Client(name: "WEB_EMBEDDED_PLAYER", version: "2.20260708.00.00", screen: "EMBED", apiKey: "", internalID: 56, userAgent: "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.5 Safari/605.1.15,gzip(gfe)"),
        ClientType.webCreator: Client(name: "WEB_CREATOR", version: "1.20260708.06.00", screen: nil, apiKey: "", internalID: 62, userAgent: nil),
        ClientType.androidEmbed: Client(name: "ANDROID_EMBEDDED_PLAYER", version: "18.11.34", screen: "EMBED", apiKey: "AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8", internalID: 3, userAgent: "com.google.android.youtube/18.11.34 (Linux; U; Android 11) gzip"),
        ClientType.tv: Client(name: "TVHTML5", version: "7.20250923.13.00", screen: nil, apiKey: "", internalID: 7, userAgent: "Mozilla/5.0 (ChromiumStylePlatform) Cobalt/25.lts.30.1034943-gold (unlike Gecko), Unknown_TV_Unknown_0/Unknown (Unknown, Unknown)"),
        ClientType.tvSamsung: Client(name: "TVHTML5", version: "5.20260707", screen: nil, apiKey: "", internalID: 7, userAgent: "Mozilla/5.0 (SMART-TV; Linux; Tizen 2.4.0) AppleWebKit/538.1 (KHTML, like Gecko) Version/2.4.0 TV Safari/538.1", deviceMake: "Samsung", deviceModel: "UKS9800", osName: "Tizen", osVersion: "2.4.0"),
        ClientType.tvEmbed: Client(name: "TVHTML5_SIMPLY_EMBEDDED_PLAYER", version: "2.0", screen: "EMBED", apiKey: "AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8", internalID: 85, userAgent: "Mozilla/5.0"),
        ClientType.ios: Client(name: "IOS", version: "20.10.4", screen: nil, apiKey: "", internalID: 5, userAgent: "com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)", deviceModel: "iPhone16,2"),
        ClientType.iosMusic: Client(name: "IOS_MUSIC", version: "5.21", screen: nil, apiKey: "AIzaSyBAETezhkwP0ZWA02RsqT1zu78Fpt0bC_s", internalID: 26, userAgent: "com.google.ios.youtubemusic/5.21 (iPhone14,3; U; CPU iOS 15_6 like Mac OS X)", deviceModel: "iPhone14,3"),
        ClientType.mediaConnectFrontend: Client(name: "MEDIA_CONNECT_FRONTEND", version: "0.1", screen: nil, apiKey: "", internalID: 0, userAgent: nil),
        ClientType.mWeb: Client(name: "MWEB", version: "2.20250925.01.00", screen: nil, apiKey: "", internalID: 2, userAgent: nil)
    ]
    
    enum ClientType: String {
        case web, webSafari, android, androidSdkless, androidMusic, androidVR, visionOS, webEmbed, webCreator, androidEmbed, tv, tvSamsung, tvEmbed, ios, iosMusic, mediaConnectFrontend, mWeb
    }
    
    private var accessToken: String?
    private var refreshToken: String?
    
    private let useOAuth: Bool
    private let allowCache: Bool
    private let session: YouTubeSession?
    
    private let apiKey: String
    private let context: Context
    private let headers: [String: String]
    private let playerParams: String?
    private let encryptedHostFlags: String?

    private let ytcfg: Extraction.YtCfg
    private let signatureTimestamp: Int?
    
    private let baseURL = "https://www.youtube.com/youtubei/v1"
    
    init(client: ClientType = .ios, signatureTimestamp: Int?, ytcfg: Extraction.YtCfg, useOAuth: Bool = false, allowCache: Bool = true, session: YouTubeSession? = nil) {
        self.context = defaultClients[client]!.context
        self.apiKey = defaultClients[client]!.apiKey
        self.headers = defaultClients[client]!.headers
        self.playerParams = defaultClients[client]!.playerParams
        self.encryptedHostFlags = client == .webEmbed ? ytcfg.embeddedPlayerEncryptedHostFlags : nil
        self.signatureTimestamp = signatureTimestamp
        self.ytcfg = ytcfg
        self.useOAuth = useOAuth
        self.allowCache = allowCache
        self.session = session
        
        if useOAuth && allowCache {
            // TODO: load from cache file
        }
    }
    
    func cacheTokens() {
        guard allowCache else { return }
        // TODO: cache access and refresh tokens
    }
    
    func refreshBearerToken(force: Bool = false) {
        guard useOAuth else { return }
        // TODO: implement refresh of access token
    }
    
    func fetchBearerToken() {
        // TODO: fetch tokens
    }
    
    private struct BaseData: Encodable {
        let context: Context
    }
    
    private var baseData: BaseData {
        return BaseData(context: context)
    }
    
    private var baseParams: [URLQueryItem] {
        [
            URLQueryItem(name: "key", value: apiKey),
            URLQueryItem(name: "contentCheckOk", value: "true"),
            URLQueryItem(name: "racyCheckOk", value: "true")
        ]
    }
    
    private func callAPI<D: Encodable, T: Decodable>(endpoint: String, query: [URLQueryItem], object: D) async throws -> T {
        let data = try JSONEncoder().encode(object)
        return try await callAPI(endpoint: endpoint, query: query, data: data)
    }
    
    private func callAPI<T: Decodable>(endpoint: String, query: [URLQueryItem], data: Data) async throws -> T {
        
        // TODO: handle oauth case
        
        var urlComponents = URLComponents(string: endpoint)!
        urlComponents.queryItems = query
        
        var request = URLRequest(url: urlComponents.url!)
        request.httpMethod = "post"
        request.httpBody = data
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue(ytcfg.userAgent ?? "Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        request.addValue("en-US,en", forHTTPHeaderField: "accept-language")
        
        request.addValue(ytcfg.visitorData ?? "", forHTTPHeaderField: "X-Goog-Visitor-Id")
        request.addValue("https://www.youtube.com", forHTTPHeaderField: "Origin")
        
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }
        
        // A caller-provided session is only attached to YouTube-owned hosts.
        session?.apply(to: &request)
        session?.applyAuthorization(to: &request)
        
        let (responseData, _) = try await URLSession.shared.data(for: request)
        
        return try JSONDecoder().decode(T.self, from: responseData)
    }
    
    struct VideoInfo: Decodable {
        let playabilityStatus: PlayabilityStatus?
        let streamingData: StreamingData?
        let videoDetails: VideoDetails?
        let adSlots: [AdSlot]?
        let adPlacements: [AdPlacement]?
        /// YouTube counts the preroll waiting period from when it sent this response.
        let receivedAt: Date

        private enum CodingKeys: String, CodingKey {
            case playabilityStatus, streamingData, videoDetails, adSlots, adPlacements
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            playabilityStatus = try container.decodeIfPresent(PlayabilityStatus.self, forKey: .playabilityStatus)
            streamingData = try container.decodeIfPresent(StreamingData.self, forKey: .streamingData)
            videoDetails = try container.decodeIfPresent(VideoDetails.self, forKey: .videoDetails)
            // ads only delay stream availability, so an unexpected ad format must not break extraction
            adSlots = try? container.decodeIfPresent([AdSlot].self, forKey: .adSlots)
            adPlacements = try? container.decodeIfPresent([AdPlacement].self, forKey: .adPlacements)
            receivedAt = Date()
        }

        struct PlayabilityStatus: Decodable {
            let status: String?
            let reason: String?
            let messages: [String]?
            let errorScreen: ErrorScreen?

            var errorScreenMessages: [String] {
                guard let errorScreen else { return [] }
                return [
                    errorScreen.playerErrorMessageRenderer?.reason?.text,
                    errorScreen.playerErrorMessageRenderer?.subreason?.text,
                    errorScreen.playerInterstitialRenderer?.content?.interstitialViewModel?.title?.text,
                    errorScreen.playerInterstitialRenderer?.content?.interstitialViewModel?.description?.text
                ].compactMap { $0 }.filter { !$0.isEmpty }
            }

            struct ErrorScreen: Decodable {
                let playerErrorMessageRenderer: PlayerErrorMessageRenderer?
                let playerInterstitialRenderer: PlayerInterstitialRenderer?
            }
            struct PlayerErrorMessageRenderer: Decodable {
                let reason: MessageText?
                let subreason: MessageText?
            }
            struct PlayerInterstitialRenderer: Decodable {
                let content: InterstitialContent?
            }
            struct InterstitialContent: Decodable {
                let interstitialViewModel: InterstitialViewModel?
            }
            struct InterstitialViewModel: Decodable {
                let title: MessageText?
                let description: MessageText?
            }
            struct MessageText: Decodable {
                let simpleText: String?
                let content: String?
                let runs: [TextRun]?
                var text: String? {
                    if let simpleText { return simpleText }
                    if let content { return content }
                    let joined = runs?.compactMap(\.text).joined() ?? ""
                    return joined.isEmpty ? nil : joined
                }
            }
            struct TextRun: Decodable {
                let text: String?
            }
        }

        struct VideoDetails: Decodable {
            let videoId: String
            let title: String?
            let shortDescription: String?
            let thumbnail: Thumbnail

            struct Thumbnail: Decodable {
                let thumbnails: [ThumbnailMetadata]

                struct ThumbnailMetadata: Decodable {
                    let url: URL
                    let width: Int
                    let height: Int
                }
            }
        }
    }
    
    struct StreamingData: Decodable {
        let expiresInSeconds: String?
        let formats: [Format]?
        let adaptiveFormats: [Format]? // actually slightly different Format object (TODO)
        let onesieStreamingUrl: String?
        let hlsManifestUrl: String?
        
        struct Format: Decodable {
            let itag: Int
            var url: String?
            let mimeType: String
            let bitrate: Int?
            let width: Int?
            let height: Int?
            let lastModified: String?
            let contentLength: String?
            let quality: String?
            let fps: Int?
            let qualityLabel: String?
            let averageBitrate: Int?
            let audioQuality: String?
            let approxDurationMs: String?
            let audioSampleRate: String?
            let audioChannels: Int?
            let audioTrack: AudioTrack?
            let drmFamilies: [String]?
            let signatureCipher: String? // not tested yet
            var s: String? // assigned from Extraction.applyDescrambler
            var sp: String? // signature parameter name from signatureCipher
        }
        
        struct AudioTrack: Decodable {
            let displayName: String
            let id: String
            let audioIsDefault: Bool
        }
    }
    
    private struct PlaybackContext: Encodable {
        let contentPlaybackContext: Context
        
        struct Context: Encodable {
            let html5Preference = "HTML5_PREF_WANTS"
            let signatureTimestamp: Int?
            let encryptedHostFlags: String?
        }
    }
    
    private struct PlayerRequest: Encodable {
        let context: Context
        let videoId: String
        let params: String?
        let playbackContext: PlaybackContext
        let contentCheckOk: Bool = true
        let racyCheckOk: Bool = true
    }
    
    private func playerRequest(forVideoID videoID: String) -> PlayerRequest {
        let playbackContext = PlaybackContext(contentPlaybackContext: PlaybackContext.Context(signatureTimestamp: signatureTimestamp, encryptedHostFlags: encryptedHostFlags))
        return PlayerRequest(context: context, videoId: videoID, params: playerParams, playbackContext: playbackContext)
    }
    
    func player(videoID: String) async throws -> VideoInfo {
        let endpoint = baseURL + "/player"
        let query = [
            URLQueryItem(name: "key", value: apiKey),
            URLQueryItem(name: "prettyPrint", value: "false")
        ].filter { !($0.value?.isEmpty ?? true) }
        let request = playerRequest(forVideoID: videoID)
        return try await callAPI(endpoint: endpoint, query: query, object: request)
    }
    
    // TODO: change result type
    func search(query: String, continuation: String? = nil) async throws -> [String: String] {
        
        struct SearchObject: Encodable {
            let context: Context
            let continuation: String?
        }
        
        let query = baseParams + [
            URLQueryItem(name: "query", value: query)
        ]
        let object = SearchObject(context: context, continuation: continuation)
        return try await callAPI(endpoint: baseURL + "/search", query: query, object: object)
    }
    
    // TODO: change result type
    func verifyAge(videoID: String) async throws -> [String: String] {
        
        struct RequestObject: Encodable {
            let nextEndpoint: NextEndpoint
            let setControvercy: Bool
            let context: Context
            
            struct NextEndpoint: Encodable {
                let urlEndpoint: URLEndpoint
            }
            
            struct URLEndpoint: Encodable {
                let url: String
            }
        }
        
        let object = RequestObject(nextEndpoint: RequestObject.NextEndpoint(urlEndpoint: RequestObject.URLEndpoint(url: "/watch?v=\(videoID)")), setControvercy: true, context: context)
        return try await callAPI(endpoint: baseURL + "/verify_age", query: baseParams, object: object)
    }
    
    // TODO: change result type
    func getTranscript(videoID: String) async throws -> [String: String] {
        let query = baseParams + [
            URLQueryItem(name: "videoID", value: videoID)
        ]
        return try await callAPI(endpoint: baseURL + "/get_transcript", query: query, object: baseData)
    }
    
}
