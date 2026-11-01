import CoreDomain
import Foundation
import RegexBuilder

/// Finds the single most likely expense amount in OCR'd receipt lines.
///
/// Indonesian and international receipts mix formats wildly: "Rp 45.000", "Rp66.000",
/// "Rp 92.200,00", "IDR 10,000.00", "€2.65", "S$12.34", "45,00 kr", and bare grouped
/// numbers like "218.000" when a two-column layout gets flattened by OCR. Candidates are
/// collected with three regexes, interpreted with separator heuristics, then ranked.
struct ReceiptAmountExtractor: Sendable {
    struct Extraction: Equatable, Sendable {
        let money: Money?
        let isLowConfidence: Bool
    }

    private struct Candidate: Sendable {
        let currency: CurrencyCode?
        let amount: Decimal
        let lineIndex: Int
        let hasTotalContext: Bool
        let isNegative: Bool
    }

    /// "Rp 45.000", "Rp66.000", "IDR 10,000.00", "€2.65", "S$12.34", "¥1,200", "SEK 45.00".
    private nonisolated(unsafe) static let prefixedAmount = Regex {
        Capture {
            ChoiceOf {
                "Rp"
                "IDR"
                "€"
                "EUR"
                "S$"
                "SGD"
                "¥"
                "JPY"
                "SEK"
                "kr"
            }
        }
        Optionally { OneOrMore(.whitespace) }
        Capture {
            OneOrMore(.digit)
            ZeroOrMore {
                ChoiceOf { "."
                    ","
                }
                OneOrMore(.digit)
            }
        }
    }.ignoresCase()

    /// Swedish-style suffixes: "45,00 kr", "45.00 SEK", "2,65 €".
    private nonisolated(unsafe) static let suffixedAmount = Regex {
        Capture {
            OneOrMore(.digit)
            ZeroOrMore {
                ChoiceOf { "."
                    ","
                }
                OneOrMore(.digit)
            }
        }
        Optionally { OneOrMore(.whitespace) }
        Capture {
            ChoiceOf {
                "kr"
                "SEK"
                "€"
            }
        }
    }.ignoresCase()

    /// Bare digit-grouped numbers ("218.000", "1.234.567"). The separator-plus-exactly-three
    /// structure excludes status-bar times ("10.23") and distances ("11.3 km").
    private nonisolated(unsafe) static let groupedAmount = Regex {
        Capture {
            OneOrMore(.digit)
            OneOrMore {
                ChoiceOf { "."
                    ","
                }
                Repeat(.digit, count: 3)
            }
        }
    }

    /// Loose check used by the merchant extractor to skip amount-bearing lines.
    static func isAmountLine(_ text: String) -> Bool {
        text.firstMatch(of: prefixedAmount) != nil
            || text.firstMatch(of: suffixedAmount) != nil
            || text.firstMatch(of: groupedAmount) != nil
    }

    /// Interprets a matched numeric string as a `Decimal` without any floating-point math.
    ///
    /// When both "." and "," appear, the last one is the decimal separator and the other is
    /// digit grouping ("92.200,00" is European, "10,000.00" is Western). With a single
    /// separator, a tail of exactly the currency's minor-unit digits reads as decimals
    /// ("€2.65", "45,00 kr"); anything else — including every bare grouped number, which
    /// has no currency — is grouping ("Rp66.000", "¥1,200").
    private static func decimal(from numeric: Substring, currency: CurrencyCode?) -> Decimal? {
        let numeric = String(numeric)
        if let lastDot = numeric.lastIndex(of: "."), let lastComma = numeric.lastIndex(of: ",") {
            let decimalSeparator = lastDot > lastComma ? "." : ","
            let groupingSeparator = decimalSeparator == "." ? "," : "."
            let normalized = numeric
                .replacingOccurrences(of: groupingSeparator, with: "")
                .replacingOccurrences(of: decimalSeparator, with: ".")
            return Decimal(string: normalized)
        }

        guard let separatorIndex = numeric.lastIndex(where: { $0 == "." || $0 == "," }) else {
            return Decimal(string: numeric)
        }
        let separator = String(numeric[separatorIndex])
        let tailCount = numeric.distance(from: numeric.index(after: separatorIndex), to: numeric.endIndex)
        let minorUnitDigits = currency?.minorUnitDigits ?? 0
        if tailCount == minorUnitDigits, tailCount > 0 {
            return Decimal(string: numeric.replacingOccurrences(of: separator, with: "."))
        }
        return Decimal(string: numeric.replacingOccurrences(of: separator, with: ""))
    }

    func extract(from lines: [RecognizedLine]) -> Extraction {
        let candidates = collectCandidates(from: lines).filter { !$0.isNegative }
        guard let winner = candidates.max(by: { ranksLower($0, than: $1) }) else {
            return Extraction(money: nil, isLowConfidence: true)
        }

        let money = try? Money(amount: winner.amount, currency: winner.currency ?? .idr)
        let totalValues = Set(candidates.filter(\.hasTotalContext).map(\.amount))
        let hasConflictingTotals = totalValues.count > 1
        let hasWeakWinner = lines[winner.lineIndex].confidence < 0.5
        return Extraction(money: money, isLowConfidence: money == nil || hasConflictingTotals || hasWeakWinner)
    }

    private func collectCandidates(from lines: [RecognizedLine]) -> [Candidate] {
        var candidates: [Candidate] = []
        for (index, line) in lines.enumerated() {
            let text = line.text
            let hasContext = hasTotalContext(at: index, in: lines)

            if let match = text.firstMatch(of: Self.prefixedAmount),
               isTokenStart(match.range.lowerBound, in: text)
            {
                appendCandidate(
                    &candidates,
                    numeric: match.output.2,
                    currency: currency(for: match.output.1),
                    lineIndex: index,
                    hasContext: hasContext,
                    matchRange: match.range,
                    text: text
                )
            }

            if let match = text.firstMatch(of: Self.suffixedAmount),
               isTokenStart(match.range.lowerBound, in: text),
               isTokenEnd(match.range.upperBound, in: text)
            {
                appendCandidate(
                    &candidates,
                    numeric: match.output.1,
                    currency: currency(for: match.output.2),
                    lineIndex: index,
                    hasContext: hasContext,
                    matchRange: match.range,
                    text: text
                )
            }

            if let match = text.firstMatch(of: Self.groupedAmount) {
                appendCandidate(
                    &candidates,
                    numeric: match.output.1,
                    currency: nil,
                    lineIndex: index,
                    hasContext: hasContext,
                    matchRange: match.range,
                    text: text
                )
            }
        }
        return candidates
    }

    private func appendCandidate(
        _ candidates: inout [Candidate],
        numeric: Substring,
        currency: CurrencyCode?,
        lineIndex: Int,
        hasContext: Bool,
        matchRange: Range<String.Index>,
        text: String
    ) {
        guard let amount = Self.decimal(from: numeric, currency: currency) else { return }
        candidates.append(
            Candidate(
                currency: currency,
                amount: amount,
                lineIndex: lineIndex,
                hasTotalContext: hasContext,
                isNegative: character(before: matchRange.lowerBound, in: text) == "-"
            )
        )
    }

    /// Ascending rank for `max(by:)`: total-keyword context first, then an explicit
    /// currency token, then the bottom-most line — totals sit at the end of receipts.
    private func ranksLower(_ lhs: Candidate, than rhs: Candidate) -> Bool {
        if lhs.hasTotalContext != rhs.hasTotalContext {
            return !lhs.hasTotalContext
        }
        if (lhs.currency != nil) != (rhs.currency != nil) {
            return lhs.currency == nil
        }
        return lhs.lineIndex < rhs.lineIndex
    }

    private func hasTotalContext(at index: Int, in lines: [RecognizedLine]) -> Bool {
        if containsTotalKeyword(lines[index].text) {
            return true
        }
        guard index > 0 else { return false }
        return containsTotalKeyword(lines[index - 1].text)
    }

    private func containsTotalKeyword(_ text: String) -> Bool {
        !Set(ReceiptVocabulary.tokens(in: text)).isDisjoint(with: ReceiptVocabulary.totalKeywords)
    }

    private func currency(for token: Substring) -> CurrencyCode? {
        switch token.lowercased() {
        case "rp", "idr": .idr
        case "€", "eur": .eur
        case "s$", "sgd": .sgd
        case "¥", "jpy": .jpy
        case "sek", "kr": .sek
        default: nil
        }
    }

    private func isTokenStart(_ index: String.Index, in text: String) -> Bool {
        guard let previous = character(before: index, in: text) else { return true }
        return !previous.isLetter && !previous.isNumber
    }

    private func isTokenEnd(_ index: String.Index, in text: String) -> Bool {
        guard index < text.endIndex else { return true }
        return !text[index].isLetter
    }

    private func character(before index: String.Index, in text: String) -> Character? {
        index > text.startIndex ? text[text.index(before: index)] : nil
    }
}
