import CoreDomain
import Foundation
import RegexBuilder

enum ReceiptAmountExtractor {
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

    /// `Regex` is not `Sendable`, so Swift 6 rejects a plain `static let`; the patterns never
    /// change, and one shared copy avoids rebuilding them on every parse.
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

    /// Bare digit groups. Exactly three digits after each separator keeps status-bar times
    /// ("10.23") and distances ("11.3 km") out.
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

    static func isAmountLine(_ text: String) -> Bool {
        text.firstMatch(of: prefixedAmount) != nil
            || text.firstMatch(of: suffixedAmount) != nil
            || text.firstMatch(of: groupedAmount) != nil
    }

    static func extract(from lines: [RecognizedLine]) -> Extraction {
        let allCandidates = collectCandidates(from: lines)
        let positiveCandidates = allCandidates.filter { !$0.isNegative }
        // Prefer positive amounts so itemized discounts never win, but fall back to signed
        // outflow amounts (e.g. ShopeePay's "-Rp21.500") when no positive amount exists.
        let candidates = positiveCandidates.isEmpty ? allCandidates : positiveCandidates
        guard let winner = candidates.max(by: { ranksLower($0, than: $1) }) else {
            return Extraction(money: nil, isLowConfidence: true)
        }

        let money = try? Money(amount: winner.amount, currency: winner.currency ?? .idr)
        // Two different totals mean OCR paired a label with the wrong number.
        let hasConflictingTotals = Set(candidates.filter(\.hasTotalContext).map(\.amount)).count > 1
        // A blurry winning line is surfaced in the UI so the user double-checks the amount.
        let hasWeakWinner = lines[winner.lineIndex].confidence < 0.5
        return Extraction(money: money, isLowConfidence: money == nil || hasConflictingTotals || hasWeakWinner)
    }

    /// Parses from a string so no `Double`/`Float` is ever involved.
    private static func decimal(from numeric: Substring, currency: CurrencyCode?) -> Decimal? {
        let numeric = String(numeric)
        if let lastDot = numeric.lastIndex(of: "."), let lastComma = numeric.lastIndex(of: ",") {
            // Both separators present: whichever comes last is the decimal one.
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
        // Three trailing digits are a thousands group ("Rp66.000", "¥1,200"); a tail within the
        // currency's minor units is decimal ("€2.65", and OCR-shortened "€2.5").
        let minorUnitDigits = currency?.minorUnitDigits ?? 0
        if tailCount == 0 || tailCount == 3 || tailCount > minorUnitDigits {
            return Decimal(string: numeric.replacingOccurrences(of: separator, with: ""))
        }
        return Decimal(string: numeric.replacingOccurrences(of: separator, with: "."))
    }

    private static func collectCandidates(from lines: [RecognizedLine]) -> [Candidate] {
        lines.enumerated().flatMap { index, line in
            candidates(in: line.text, lineIndex: index, hasContext: hasTotalContext(at: index, in: lines))
        }
    }

    private static func candidates(in text: String, lineIndex: Int, hasContext: Bool) -> [Candidate] {
        var candidates: [Candidate] = []
        var claimedRanges: [Range<String.Index>] = []

        if let match = text.firstMatch(of: prefixedAmount),
           isTokenStart(match.range.lowerBound, in: text),
           let candidate = makeCandidate(
               numeric: match.output.2,
               currency: currency(for: match.output.1),
               lineIndex: lineIndex,
               hasTotalContext: hasContext,
               matchRange: match.range,
               text: text
           )
        {
            candidates.append(candidate)
            claimedRanges.append(match.range)
        }

        if let match = text.firstMatch(of: suffixedAmount),
           isTokenStart(match.range.lowerBound, in: text),
           isTokenEnd(match.range.upperBound, in: text),
           let candidate = makeCandidate(
               numeric: match.output.1,
               currency: currency(for: match.output.2),
               lineIndex: lineIndex,
               hasTotalContext: hasContext,
               matchRange: match.range,
               text: text
           )
        {
            candidates.append(candidate)
            claimedRanges.append(match.range)
        }

        // A grouped match inside an already-parsed amount is the same number counted twice, and
        // would otherwise look like a conflicting total ("Total €1.234,56" → 1234.56 and 1234).
        // Deliberately no token-start guard: OCR glues junk prefixes onto numbers ("-RD21.500").
        for match in text.matches(of: groupedAmount) {
            if claimedRanges.contains(where: { $0.overlaps(match.range) }) {
                continue
            }
            if let candidate = makeCandidate(
                numeric: match.output.1,
                currency: nil,
                lineIndex: lineIndex,
                hasTotalContext: hasContext,
                matchRange: match.range,
                text: text
            ) {
                candidates.append(candidate)
            }
            break
        }

        return candidates
    }

    private static func makeCandidate(
        numeric: Substring,
        currency: CurrencyCode?,
        lineIndex: Int,
        hasTotalContext: Bool,
        matchRange: Range<String.Index>,
        text: String
    ) -> Candidate? {
        guard let amount = decimal(from: numeric, currency: currency) else { return nil }
        return Candidate(
            currency: currency,
            amount: amount,
            lineIndex: lineIndex,
            hasTotalContext: hasTotalContext,
            // Marks discount/refund lines so they lose to positive totals when both appear.
            isNegative: character(before: matchRange.lowerBound, in: text) == "-"
        )
    }

    /// Ascending rank for `max(by:)`: total context, then explicit currency, then the
    /// bottom-most line — totals sit at the end of a receipt.
    private static func ranksLower(_ lhs: Candidate, than rhs: Candidate) -> Bool {
        if lhs.hasTotalContext != rhs.hasTotalContext {
            return !lhs.hasTotalContext
        }
        if (lhs.currency != nil) != (rhs.currency != nil) {
            return lhs.currency == nil
        }
        return lhs.lineIndex < rhs.lineIndex
    }

    private static func hasTotalContext(at index: Int, in lines: [RecognizedLine]) -> Bool {
        if containsTotalKeyword(lines[index].text) {
            return true
        }
        // OCR often puts the label ("Total", "Payment Details") one line above the number.
        guard index > 0 else { return false }
        return containsTotalKeyword(lines[index - 1].text)
    }

    private static func containsTotalKeyword(_ text: String) -> Bool {
        !Set(ReceiptVocabulary.tokens(in: text)).isDisjoint(with: ReceiptVocabulary.totalKeywords)
    }

    private static func currency(for token: Substring) -> CurrencyCode? {
        switch token.lowercased() {
        case "rp", "idr": .idr
        case "€", "eur": .eur
        case "s$", "sgd": .sgd
        case "¥", "jpy": .jpy
        case "sek", "kr": .sek
        default: nil
        }
    }

    /// Rejects a match glued to the end of a word, e.g. OCR noise like "AbRp 5.000".
    private static func isTokenStart(_ index: String.Index, in text: String) -> Bool {
        guard let previous = character(before: index, in: text) else { return true }
        return !previous.isLetter && !previous.isNumber
    }

    /// Rejects a suffix match followed by a letter: "45 kraft" is not 45 SEK.
    private static func isTokenEnd(_ index: String.Index, in text: String) -> Bool {
        guard index < text.endIndex else { return true }
        return !text[index].isLetter
    }

    private static func character(before index: String.Index, in text: String) -> Character? {
        index > text.startIndex ? text[text.index(before: index)] : nil
    }
}
