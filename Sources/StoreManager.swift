import Foundation
import StoreKit

struct FallbackPlan: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let price: String
    let badge: String
}

@MainActor
final class StoreManager: ObservableObject {
    static let productIDs: [String] = [
        "com.jetuil.flipfast.monthly",
        "com.jetuil.flipfast.lifetime"
    ]

    static let fallbackPlans: [FallbackPlan] = [
        FallbackPlan(id: "com.jetuil.flipfast.monthly", title: "Monthly Reseller", subtitle: "3-day free trial, then $4.99/month", price: "$4.99", badge: ""),
        FallbackPlan(id: "com.jetuil.flipfast.lifetime", title: "Lifetime Reseller", subtitle: "One-time unlock, unlimited flips", price: "$19.99", badge: "BEST VALUE")
    ]

    @Published private(set) var products: [Product] = []
    @Published private(set) var isPro: Bool = false
    @Published var isPurchasing: Bool = false
    @Published var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task {
            for await result in Transaction.updates {
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await refreshEntitlements()
                }
            }
        }
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    func loadProducts() async {
        do {
            let loaded = try await Product.products(for: Self.productIDs)
            self.products = loaded.sorted { $0.price < $1.price }
        } catch {
            self.statusMessage = nil
        }
    }

    func refreshEntitlements() async {
        var unlocked = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result {
                if Self.productIDs.contains(transaction.productID) && transaction.revocationDate == nil {
                    unlocked = true
                }
            }
        }
        self.isPro = unlocked
    }

    func purchase(productID: String) async {
        isPurchasing = true
        defer { isPurchasing = false }

        if let product = products.first(where: { $0.id == productID }) {
            do {
                let result = try await product.purchase()
                switch result {
                case .success(let verification):
                    if case .verified(let transaction) = verification {
                        await transaction.finish()
                        await refreshEntitlements()
                        statusMessage = "Pro unlocked!"
                    }
                case .userCancelled:
                    break
                case .pending:
                    statusMessage = "Purchase pending approval."
                @unknown default:
                    break
                }
            } catch {
                statusMessage = "Purchase failed: \(error.localizedDescription)"
            }
        } else {
            statusMessage = "Configure StoreKit / App Store Connect products to test live purchase."
        }
    }

    func restorePurchases() async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            statusMessage = isPro ? "Purchases restored!" : "No active purchases found."
        } catch {
            statusMessage = "Restore failed: \(error.localizedDescription)"
        }
    }
}
