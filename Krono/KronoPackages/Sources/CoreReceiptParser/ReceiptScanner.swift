import CoreDomain
import Foundation

public struct ReceiptScanner: ReceiptParsing {
    private let downsampler: ImageDownsampler
    private let recognizer: any TextRecognizing
    private let classifier: CategoryClassifier

    public init(merchantMemory: (any MerchantCategoryMemory)? = nil) {
        self.init(classifier: CategoryClassifier(memory: merchantMemory))
    }

    init(
        classifier: CategoryClassifier,
        downsampler: ImageDownsampler = ImageDownsampler(),
        recognizer: any TextRecognizing = VisionTextRecognizer()
    ) {
        self.classifier = classifier
        self.downsampler = downsampler
        self.recognizer = recognizer
    }

    public func scan(imageData: Data) async throws -> ParsedReceipt {
        let image = try downsampler.downsample(imageData)
        let lines = try await recognizer.recognizeText(in: image)
        let parsed = ReceiptTextParser.parse(lines)
        let category = await classifier.classify(merchantName: parsed.merchantName, context: lines.map(\.text))
        return ParsedReceipt(
            merchantName: parsed.merchantName,
            money: parsed.money,
            category: category,
            isLowConfidence: parsed.isLowConfidence
        )
    }
}
