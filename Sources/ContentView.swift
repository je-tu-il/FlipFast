import SwiftUI
import UIKit

struct FlipRecord: Identifiable, Codable {
    var id = UUID()
    let itemName: String
    let platform: String
    let netProfit: Double
    let roiPercent: Double
    let date: Date
}

struct ContentView: View {
    @ObservedObject var store: StoreManager
    @AppStorage("flipfast_records_json") private var recordsJSON: String = "[]"
    @State private var records: [FlipRecord] = []

    @State private var itemName = ""
    @State private var buyPriceText = "25"
    @State private var sellPriceText = "65"
    @State private var shippingText = "5"
    @State private var selectedPlatform = "eBay (13%)"
    @State private var showPaywall = false

    private let platforms: [(String, Double)] = [
        ("Vinted (0%)", 0.0),
        ("eBay (13%)", 0.13),
        ("Depop (10%)", 0.10),
        ("StockX (9.5%)", 0.095),
        ("Leboncoin (0%)", 0.0),
    ]

    private var feeRate: Double {
        platforms.first(where: { $0.0 == selectedPlatform })?.1 ?? 0.13
    }

    private var buyPrice: Double { Double(buyPriceText.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var sellPrice: Double { Double(sellPriceText.replacingOccurrences(of: ",", with: ".")) ?? 0 }
    private var shippingCost: Double { Double(shippingText.replacingOccurrences(of: ",", with: ".")) ?? 0 }

    private var platformFee: Double { sellPrice * feeRate }
    private var netProfit: Double { sellPrice - buyPrice - shippingCost - platformFee }
    private var roi: Double { buyPrice > 0 ? (netProfit / buyPrice) * 100.0 : 0 }

    var body: some View {
        NavigationStack {
            Form {
                Section("Deal Verdict") {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("NET PROFIT")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            Text(String(format: "$%.2f", netProfit))
                                .font(.system(size: 36, weight: .black, design: .rounded))
                                .foregroundStyle(netProfit > 0 ? .green : .red)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("ROI")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                            Text(String(format: "%.0f%%", roi))
                                .font(.title2.bold())
                                .foregroundStyle(roi >= 30 ? .green : .orange)
                            Text(roi >= 30 ? "BUY" : (netProfit > 0 ? "THIN" : "PASS"))
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background((roi >= 30 ? Color.green : Color.orange).opacity(0.2), in: Capsule())
                        }
                    }
                    Text(String(format: "Platform fee: $%.2f · Shipping: $%.2f", platformFee, shippingCost))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Calculator") {
                    TextField("Item Name (e.g. Vintage Nike Jacket)", text: $itemName)
                    Picker("Platform", selection: $selectedPlatform) {
                        ForEach(platforms, id: \.0) { p in
                            Text(p.0).tag(p.0)
                        }
                    }
                    HStack {
                        Text("Buy ($)")
                        Spacer()
                        TextField("0", text: $buyPriceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Sell ($)")
                        Spacer()
                        TextField("0", text: $sellPriceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }
                    HStack {
                        Text("Shipping / Box ($)")
                        Spacer()
                        TextField("0", text: $shippingText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    Button("Log Flip to Ledger") {
                        if !store.isPro && records.count >= 5 {
                            showPaywall = true
                        } else {
                            let rec = FlipRecord(
                                itemName: itemName.isEmpty ? "Flip #\(records.count + 1)" : itemName,
                                platform: selectedPlatform,
                                netProfit: netProfit,
                                roiPercent: roi,
                                date: Date()
                            )
                            records.insert(rec, at: 0)
                            itemName = ""
                            saveRecords()
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        }
                    }
                    .font(.headline)
                }

                Section("Flip Ledger (\(records.count))") {
                    if records.isEmpty {
                        Text("No flips logged yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(records) { rec in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(rec.itemName).font(.headline)
                                    Text(rec.platform).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                VStack(alignment: .trailing) {
                                    Text(String(format: "+$%.2f", rec.netProfit))
                                        .bold()
                                        .foregroundStyle(rec.netProfit >= 0 ? .green : .red)
                                    Text(String(format: "%.0f%% ROI", rec.roiPercent))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .onDelete { offsets in
                            records.remove(atOffsets: offsets)
                            saveRecords()
                        }
                    }
                }
            }
            .navigationTitle("FlipFast")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showPaywall = true } label: {
                        Image(systemName: "crown.fill").foregroundStyle(.yellow)
                    }
                }
            }
            .onAppear(perform: loadRecords)
            .sheet(isPresented: $showPaywall) {
                PaywallView(store: store)
            }
        }
    }

    private func loadRecords() {
        guard let data = recordsJSON.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([FlipRecord].self, from: data) else { return }
        records = decoded
    }

    private func saveRecords() {
        if let data = try? JSONEncoder().encode(records),
           let str = String(data: data, encoding: .utf8) {
            recordsJSON = str
        }
    }
}
