import SwiftUI
import StoreKit

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: StoreManager
    @State private var selectedID: String = "com.jetuil.flipfast.monthly"

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 10) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.yellow)
                            .padding(.top, 12)
                        Text("FlipFast Pro")
                            .font(.largeTitle.bold())
                        Text("Instant reseller margin, fees & ROI calculator.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        BenefitRow(text: "Unlimited flip inventory & profit ledger")
                        BenefitRow(text: "All marketplace presets (Vinted, eBay, StockX, Depop)")
                        BenefitRow(text: "Net ROI analytics & Buy/Pass thresholds")
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))

                    VStack(spacing: 10) {
                        ForEach(StoreManager.fallbackPlans) { plan in
                            let liveProduct = store.products.first(where: { $0.id == plan.id })
                            Button {
                                selectedID = plan.id
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 6) {
                                            Text(liveProduct?.displayName ?? plan.title)
                                                .font(.headline)
                                            if !plan.badge.isEmpty {
                                                Text(plan.badge)
                                                    .font(.caption2.bold())
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 2)
                                                    .background(Color.accentColor.opacity(0.2), in: Capsule())
                                            }
                                        }
                                        Text(plan.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(liveProduct?.displayPrice ?? plan.price)
                                        .font(.headline.bold())
                                }
                                .padding()
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(selectedID == plan.id ? Color.accentColor : Color.gray.opacity(0.3), lineWidth: selectedID == plan.id ? 2 : 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        Task { await store.purchase(productID: selectedID) }
                    } label: {
                        HStack {
                            if store.isPurchasing {
                                ProgressView().tint(.white)
                            } else {
                                Text("Continue")
                                    .font(.headline.bold())
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)
                    }
                    .disabled(store.isPurchasing)

                    if let msg = store.statusMessage {
                        Text(msg)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    HStack(spacing: 16) {
                        Button("Restore") {
                            Task { await store.restorePurchases() }
                        }
                        Link("Privacy & Terms", destination: URL(string: "https://je-tu-il.github.io/apps-privacy.html")!)
                        Link("Support", destination: URL(string: "https://je-tu-il.github.io/apps-support.html")!)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 16)
                }
                .padding(.horizontal)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

private struct BenefitRow: View {
    let text: String
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text(text)
                .font(.subheadline)
            Spacer()
        }
    }
}
