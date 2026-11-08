import CoreDomain
import CorePersistence
import CoreReceiptParser

struct RepositoryMerchantCategoryMemory: MerchantCategoryMemory {
    let repository: TransactionRepository

    func mostRecentCategory(forMerchant merchantName: String) async -> ExpenseCategory? {
        await MainActor.run {
            try? repository.mostRecentCategory { ReceiptVocabulary.normalizedMerchant($0) == merchantName }
        }
    }
}
