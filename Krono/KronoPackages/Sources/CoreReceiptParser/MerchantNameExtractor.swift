import Foundation

/// Picks the most likely merchant name from OCR'd receipt lines.
///
/// Three fallbacks in priority order: (a) a labeled field such as "Pay To", "Merchant:",
/// "Restaurant location", or "To:" whose value sits on the same or next line; (b) the first
/// content line carrying a category keyword ("JCO DONUTS n COFFEE SA JO"); (c) the first
/// remaining content line ("m-Transfer"). When nothing survives the filters — pure bank
/// transfer confirmations — the result is nil.
struct MerchantNameExtractor: Sendable {
    private static func isStrongLabelLine(_ text: String) -> Bool {
        let labelPart = text.contains(":") ? text.split(separator: ":", maxSplits: 1).first
            .map(String.init) ?? "" : text
        let labelTokens = ReceiptVocabulary.tokens(in: labelPart)
        return !labelTokens.isEmpty
            && labelTokens.count <= 3
            && labelTokens.allSatisfy { ReceiptVocabulary.strongMerchantLabels.contains($0) }
    }

    private static func valueAfterColon(in text: String) -> String? {
        guard let colon = text.firstIndex(of: ":") else { return nil }
        let value = String(text[text.index(after: colon)...]).trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private static func isMerchantCandidate(_ line: RecognizedLine) -> Bool {
        line.confidence >= 0.5 && isMerchantText(line.text)
    }

    private static func isMerchantText(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        // At least one real word of four or more letters; status-bar OCR noise like
        // "•sil 4G O" only yields short fragments ("sil", "G", "O").
        let letterRuns = trimmed.split(whereSeparator: { !$0.isLetter })
        guard letterRuns.contains(where: { $0.count >= 4 }), !ReceiptAmountExtractor.isAmountLine(trimmed),
              !isDateLike(trimmed) else { return false }
        return !ReceiptVocabulary.isLabelLine(trimmed) && !ReceiptVocabulary.isChromeLine(trimmed)
    }

    private static func containsCategoryKeyword(_ text: String) -> Bool {
        !Set(ReceiptVocabulary.tokens(in: text)).isDisjoint(with: ReceiptVocabulary.categoryKeywords.keys)
    }

    private static func isDateLike(_ text: String) -> Bool {
        text.contains(":") || text.range(of: #"\d[-/]\d"#, options: .regularExpression) != nil
    }

    func extract(from lines: [RecognizedLine]) -> String? {
        if let labeled = labeledMerchant(in: lines) {
            return labeled
        }
        let contentLines = lines.filter(Self.isMerchantCandidate)
        if let keyword = contentLines.first(where: { Self.containsCategoryKeyword($0.text) }) {
            return keyword.text
        }
        return contentLines.first?.text
    }

    private func labeledMerchant(in lines: [RecognizedLine]) -> String? {
        for (index, line) in lines.enumerated() where Self.isStrongLabelLine(line.text) {
            if let value = Self.valueAfterColon(in: line.text),
               line.confidence >= 0.5,
               Self.isMerchantText(value)
            {
                return value
            }
            if index + 1 < lines.count,
               Self.isMerchantCandidate(lines[index + 1])
            {
                return lines[index + 1].text
            }
        }
        return nil
    }
}
