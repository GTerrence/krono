import Foundation

enum MerchantNameExtractor {
    static func extract(from lines: [RecognizedLine]) -> String? {
        if let labeled = labeledMerchant(in: lines) {
            return labeled
        }
        let contentLines = lines.filter(isMerchantCandidate)
        // A known category keyword ("JCO DONUTS n COFFEE SA JO") is a safer bet than position.
        if let keyword = contentLines.first(where: { containsCategoryKeyword($0.text) }) {
            return cleanedMerchant(keyword.text)
        }
        return contentLines.first.map { cleanedMerchant($0.text) }
    }

    private static func labeledMerchant(in lines: [RecognizedLine]) -> String? {
        for (index, line) in lines.enumerated() where isStrongLabelLine(line.text) {
            if let value = valueAfterColon(in: line.text),
               line.confidence >= 0.5,
               isMerchantText(value)
            {
                return cleanedMerchant(value)
            }
            // When the label has no inline value, the merchant is usually the next line.
            if index + 1 < lines.count, isMerchantCandidate(lines[index + 1]) {
                return cleanedMerchant(lines[index + 1].text)
            }
        }
        return nil
    }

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
        let letterRuns = trimmed.split(whereSeparator: { !$0.isLetter })
        // Status-bar OCR noise ("•sil 4G O") only yields fragments shorter than four letters.
        guard letterRuns.contains(where: { $0.count >= 4 }), !ReceiptAmountExtractor.isAmountLine(trimmed),
              !isDateLike(trimmed) else { return false }
        return !ReceiptVocabulary.isLabelLine(trimmed) && !ReceiptVocabulary.isChromeLine(trimmed)
    }

    private static func cleanedMerchant(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespacesAndNewlines)
        while result.last == ":" {
            result.removeLast()
            result = result.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return result
    }

    private static func containsCategoryKeyword(_ text: String) -> Bool {
        !Set(ReceiptVocabulary.tokens(in: text)).isDisjoint(with: ReceiptVocabulary.categoryKeywords.keys)
    }

    private static func isDateLike(_ text: String) -> Bool {
        text.range(of: #"\d[-/:]\d"#, options: .regularExpression) != nil
    }
}
