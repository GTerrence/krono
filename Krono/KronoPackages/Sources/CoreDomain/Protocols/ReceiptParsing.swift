import Foundation

public protocol ReceiptParsing: Sendable {
    func scan(imageData: Data) async throws -> ParsedReceipt
}
