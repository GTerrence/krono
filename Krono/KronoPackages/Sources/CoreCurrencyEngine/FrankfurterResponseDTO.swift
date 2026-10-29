import Foundation

struct FrankfurterResponseDTO: Decodable {
    let base: String
    let date: String
    let rates: [String: Decimal]
}
