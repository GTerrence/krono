import Foundation
import ImageIO

public enum ImageDownsamplerError: Error, Equatable, Sendable {
    case unreadableImage
    case thumbnailFailed
}

// TODO: Update to internal
public struct ImageDownsampler: Sendable {
    public static let defaultMaxPixelSize = 1600

    private let maxPixelSize: Int

    public init(maxPixelSize: Int = Self.defaultMaxPixelSize) {
        self.maxPixelSize = maxPixelSize
    }

    public func downsample(_ data: Data) throws -> CGImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetCount(source) > 0
        else {
            throw ImageDownsamplerError.unreadableImage
        }

        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? maxPixelSize
        let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? maxPixelSize

        let options: [CFString: Any] = [
            // Build from the full image; embedded EXIF thumbnails are ~160px, too small for OCR.
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            // Apply EXIF rotation so text is upright for Vision.
            kCGImageSourceCreateThumbnailWithTransform: true,
            // Decode pixels inside this call so the memory cost is measured here, not on first draw.
            kCGImageSourceShouldCacheImmediately: true,
            // Cap on the longest edge (aspect kept); the min() stops small images from being upscaled.
            kCGImageSourceThumbnailMaxPixelSize: min(maxPixelSize, max(width, height)),
        ]

        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw ImageDownsamplerError.thumbnailFailed
        }
        return image
    }
}
