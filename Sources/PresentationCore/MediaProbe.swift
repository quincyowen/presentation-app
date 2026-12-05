import Foundation

public struct MediaFacts: Equatable {
    public var duration: Double?
    public var width: Int?
    public var height: Int?
    public var thumbnailJPEG: Data?

    public init(duration: Double? = nil, width: Int? = nil, height: Int? = nil, thumbnailJPEG: Data? = nil) {
        self.duration = duration
        self.width = width
        self.height = height
        self.thumbnailJPEG = thumbnailJPEG
    }
}

/// Reads duration, pixel size, and a still thumbnail. Implementations must not open a player or the speakers.
public protocol MediaProbing {
    func inspect(file: URL, kind: LibraryMediaKind) -> MediaFacts
}

/// Used on Linux and in tests. A sibling `file.ext.facts.json` can supply duration and size.
public struct StubMediaProbe: MediaProbing {
    public var preset: [String: MediaFacts]

    public init(preset: [String: MediaFacts] = [:]) {
        self.preset = preset
    }

    public func inspect(file: URL, kind: LibraryMediaKind) -> MediaFacts {
        if let facts = preset[file.path] ?? preset[file.lastPathComponent] {
            return MediaFacts(duration: facts.duration, width: facts.width, height: facts.height, thumbnailJPEG: nil)
        }
        let sidecar = URL(fileURLWithPath: file.path + ".facts.json")
        guard let data = try? Data(contentsOf: sidecar),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return MediaFacts()
        }
        let duration = object["duration"] as? Double ?? (object["duration"] as? Int).map(Double.init)
        let width = object["width"] as? Int ?? (object["width"] as? Double).map { Int($0) }
        let height = object["height"] as? Int ?? (object["height"] as? Double).map { Int($0) }
        return MediaFacts(duration: duration, width: width, height: height, thumbnailJPEG: nil)
    }
}

public enum MediaProbeFactory {
    public static func make() -> MediaProbing {
        #if canImport(AVFoundation)
        return AVMediaProbe()
        #else
        return StubMediaProbe()
        #endif
    }
}

#if canImport(AVFoundation)
import AVFoundation
import CoreGraphics
import CoreMedia
import ImageIO

public struct AVMediaProbe: MediaProbing {
    public init() {}

    public func inspect(file: URL, kind: LibraryMediaKind) -> MediaFacts {
        if kind == .image {
            return Self.imageFacts(file)
        }
        return Self.assetFacts(file, kind: kind)
    }

    private static func imageFacts(_ file: URL) -> MediaFacts {
        #if canImport(ImageIO) && canImport(CoreGraphics)
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil) else { return MediaFacts() }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = properties?[kCGImagePropertyPixelWidth] as? Int
        let height = properties?[kCGImagePropertyPixelHeight] as? Int
        let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 320,
            kCGImageSourceCreateThumbnailWithTransform: true,
        ] as CFDictionary)
        return MediaFacts(duration: nil, width: width, height: height, thumbnailJPEG: thumbnail.flatMap(jpegData))
        #else
        return MediaFacts()
        #endif
    }

    /// Metadata and one still frame. This does not create an AVPlayer, so the file stays silent.
    private static func assetFacts(_ file: URL, kind: LibraryMediaKind) -> MediaFacts {
        let asset = AVURLAsset(url: file)
        let time = asset.duration
        var duration: Double?
        if time.isValid && !time.isIndefinite {
            let seconds = CMTimeGetSeconds(time)
            if seconds.isFinite, seconds > 0 { duration = seconds }
        }
        var width: Int?
        var height: Int?
        var thumbnail: Data?
        if kind == .video, let track = asset.tracks(withMediaType: .video).first {
            let oriented = track.naturalSize.applying(track.preferredTransform)
            let pixelsWide = Int(abs(oriented.width).rounded())
            let pixelsHigh = Int(abs(oriented.height).rounded())
            if pixelsWide > 0 { width = pixelsWide }
            if pixelsHigh > 0 { height = pixelsHigh }
            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 320, height: 180)
            let at = CMTime(seconds: min(0.5, duration ?? 0), preferredTimescale: 600)
            if let image = try? generator.copyCGImage(at: at, actualTime: nil) {
                thumbnail = jpegData(image)
            }
        }
        return MediaFacts(duration: duration, width: width, height: height, thumbnailJPEG: thumbnail)
    }

    private static func jpegData(_ image: CGImage) -> Data? {
        #if canImport(ImageIO)
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: 0.7] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
        #else
        return nil
        #endif
    }
}
#endif
