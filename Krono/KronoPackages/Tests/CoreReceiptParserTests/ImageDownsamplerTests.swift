import CoreGraphics
@testable import CoreReceiptParser
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

private func makePNG(width: Int, height: Int) throws -> Data {
    let context = try #require(CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ))
    context.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let image = try #require(context.makeImage())

    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(
        data as CFMutableData,
        UTType.png.identifier as CFString,
        1,
        nil
    ))
    CGImageDestinationAddImage(destination, image, nil)
    try #require(CGImageDestinationFinalize(destination))
    return data as Data
}

@Test
func capsLongestEdgeAndNeverUpscales() throws {
    let downsampler = ImageDownsampler()

    let landscape = try downsampler.downsample(makePNG(width: 4000, height: 2000))
    #expect(landscape.width == 1600 && landscape.height == 800)

    let portrait = try downsampler.downsample(makePNG(width: 2000, height: 4000))
    #expect(portrait.width == 800 && portrait.height == 1600)

    let small = try downsampler.downsample(makePNG(width: 800, height: 600))
    #expect(small.width == 800 && small.height == 600)

    let configured = try ImageDownsampler(maxPixelSize: 2048).downsample(makePNG(width: 4000, height: 2000))
    #expect(configured.width == 2048 && configured.height == 1024)
}

@Test
func rejectsNonImageData() {
    #expect(throws: ImageDownsamplerError.unreadableImage) {
        try ImageDownsampler().downsample(Data("not an image".utf8))
    }
}
