import CoreDomain
import CorePersistence
import CoreReceiptParser

struct RepositoryMerchantCategoryMemory: MerchantCategoryMemory {
    let repository: any TransactionRepositoryProtocol

    func mostRecentCategory(forMerchant merchantName: String) async -> ExpenseCategory? {
        try? await repository.mostRecentCategory { ReceiptVocabulary.normalizedMerchant($0) == merchantName }
    }
}
