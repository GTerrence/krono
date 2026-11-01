@testable import CoreReceiptParser
import Foundation
import Testing

@Test(arguments: [
    ("gofood", "218.000"),
    ("m-bca", "92.200"),
    ("myBCA", "10,000.00"),
    ("ovo", "66.000"),
    ("shopee", "21.500"),
])
func recognizesAmountFromSample(name: String, expected: String) async throws {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "png"))
    let image = try ImageDownsampler().downsample(Data(contentsOf: url))

    let lines = try await VisionTextRecognizer().recognizeText(in: image)

    #expect(lines.contains { $0.text.contains(expected) })
}
