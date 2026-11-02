@testable import CoreReceiptParser
import Testing

@Test
func embeddingAdapterMatchesCaseInsensitivelyAndRejectsUnknownWords() async {
    let embedding = NLEmbeddingWordDistance()
    // The English asset downloads on demand, so a machine without it cannot exercise the adapter.
    guard let distance = await embedding.distance(between: "COFFEE", and: "coffee") else { return }

    #expect(distance == 0)
    #expect(await embedding.distance(between: "zzzzq", and: "coffee") == nil)
}
