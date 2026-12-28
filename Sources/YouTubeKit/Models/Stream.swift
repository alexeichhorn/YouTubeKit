//
//  Stream.swift
//  YouTubeKit
//
//  Created by Alexander Eichhorn on 06.09.21.
//

import Foundation

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
public struct Stream: Sendable {
    
    public let url: URL
    public let itag: ITag
    public let videoCodec: VideoCodec?
    public let audioCodec: AudioCodec?
    
    public let fileExtension: FileExtension
    
    public let bitrate: Int?
    public let averageBitrate: Int?
    
    @available(*, deprecated, message: "Might be empty if using remote fetching method. Use `videoCodec`, `audioCodec` or `fileExtension` instead.")
    public let mimeType: String
    
    @available(*, deprecated, message: "Might be empty if using remote fetching method. Use `videoCodec`, `audioCodec` or `fileExtension` instead.")
    public let type: String
        
    @available(*, deprecated, message: "Might be empty if using remote fetching method. Use `videoCodec`, `audioCodec` or `fileExtension` instead.")
    public let subtype: String
    
    /// Approximate duration of this stream in seconds, if supplied by the local player response.
    public let approximateDuration: TimeInterval?

    private let filesize: Int?
    
    /// Earliest time YouTube serves `url`. A request before that can fail with 403 for the lifetime of the URL,
    /// so call `waitUntilAvailable()` before requesting `url` yourself.
    public let availableAt: Date
    
    init(format: InnerTube.StreamingData.Format, availableAt: Date) throws {
        guard let url = format.url.flatMap({ URL(string: $0) }),
              let itag = ITag(format.itag) else {
            throw YouTubeKitError.extractError
        }
        
        self.url = url
        self.itag = itag
        
        let codecs: [String]
        (self.mimeType, codecs) = try Extraction.mimeTypeCodec(format.mimeType)
        
        let mimeTypeComponents = self.mimeType.components(separatedBy: "/")
        self.type = mimeTypeComponents.first ?? ""
        self.subtype = mimeTypeComponents[safe: 1] ?? ""
        
        self.fileExtension = FileExtension(mimeType: self.mimeType)
        
        // codec decoding
        if codecs.count >= 2 {
            self.videoCodec = VideoCodec(rawValue: codecs[0])
            self.audioCodec = AudioCodec(rawValue: codecs[1])
        } else if let codec = codecs.first {
            if self.type == "audio" {
                self.audioCodec = AudioCodec(rawValue: codec)
                self.videoCodec = nil
            } else {
                self.videoCodec = VideoCodec(rawValue: codec)
                self.audioCodec = nil
            }
        } else {
            throw YouTubeKitError.extractError
        }
        
        self.bitrate = format.bitrate
        self.averageBitrate = format.averageBitrate
        self.approximateDuration = format.approxDurationMs.flatMap { value in
            guard let milliseconds = Int64(value), milliseconds > 0 else { return nil }
            return TimeInterval(milliseconds) / 1000
        }
        self.filesize = format.contentLength.flatMap { Int($0) }
        self.availableAt = availableAt
    }
    
    init(remoteStream: RemoteStream) throws {
        guard let itag = ITag(remoteStream.itag) else {
            throw YouTubeKitError.extractError
        }
        
        self.url = remoteStream.url
        self.itag = itag
        self.videoCodec = remoteStream.videoCodec.map { VideoCodec(rawValue: $0) }
        self.audioCodec = remoteStream.audioCodec.map { AudioCodec(rawValue: $0) }
        
        if self.videoCodec == nil && self.audioCodec == nil {
            throw YouTubeKitError.extractError
        }
        
        self.fileExtension = FileExtension(rawValue: remoteStream.ext) ?? .unknown
        
        self.bitrate = remoteStream.videoBitrate ?? remoteStream.audioBitrate
        self.averageBitrate = remoteStream.averageBitrate
        self.approximateDuration = nil
        self.filesize = remoteStream.filesize
        
        // created right after the streams arrive, so latency only makes this later than needed
        self.availableAt = Date().addingTimeInterval(TimeInterval(remoteStream.availableInMs ?? 0) / 1000)
        
        // Backward compatibility for deprecated `subtype` and `mimeType`
        self.type = (remoteStream.videoCodec != nil) ? "video" : "audio"
        self.subtype = ""
        self.mimeType = ""
    }
    
    /// whether the stream is DASH
    public var isAdaptive: Bool {
        videoCodec == nil || audioCodec == nil
    }
    
    /// video and audio in same stream
    /// opposite of adaptive (is not DASH)
    public var isProgressive: Bool {
        !isAdaptive
    }
    
    public var isDash: Bool {
        itag.isDash
    }
    
    /// Whether the stream only contains audio.
    public var includesAudioTrack: Bool {
        audioCodec != nil
    }
    
    /// Whether the stream only contains video.
    public var includesVideoTrack: Bool {
        videoCodec != nil
    }
    
    /// Whether the stream contains both audio and video tracks.
    /// - note: alias of `isProgressive`
    @inlinable public var includesVideoAndAudioTrack: Bool {
        isProgressive
    }
    
    /// Whether the stream can be played inside the native `AVPlayer`
    public var isNativelyPlayable: Bool {
        (videoCodec?.isNativelyPlayable ?? true) && (audioCodec?.isNativelyPlayable ?? true)
    }
    
    /// Suspends until `availableAt`. Returns immediately if the stream is already available.
    public func waitUntilAvailable() async throws {
        let delay = availableAt.timeIntervalSinceNow
        guard delay > 0 else { return }
        try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
    }
    
    /// smaller pixel size of resolution (e.g. 1080 for 1080p)
    /// - note: is nil, if no video available
    public var videoResolution: Int? {
        itag.videoResolution
    }
    
}
