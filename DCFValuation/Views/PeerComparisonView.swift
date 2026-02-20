import SwiftUI

struct PeerComparisonView: View {
    @ObservedObject var viewModel: DCFViewModel
    @State private var selectedMetric: PeerMetric = .per
    @State private var showImpliedPrice = true

    enum PeerMetric: String, CaseIterable, Identifiable {
        case per = "PER"
        case pbr = "PBR"
        case evEbitda = "EV/EBITDA"
        case psr = "PSR"
        case roe = "ROE"
        case margin = "営業利益率"
        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Implied price by multiples
                if let comparison = viewModel.peerComparison {
                    impliedPriceCard(comparison: comparison)
                    metricSelectorCard
                    chartCard(comparison: comparison)
                    fullTableCard(comparison: comparison)
                } else {
                    Text("同業他社データを準備中...")
                        .foregroundColor(.white.opacity(0.5))
                        .padding(40)
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.07, green: 0.10, blue: 0.18))
    }

    // MARK: - Implied Price Card
    private func impliedPriceCard(comparison: PeerComparisonSummary) -> some View {
        let target = comparison.targetStock
        return VStack(spacing: 14) {
            Text("マルチプル法による理論株価")
                .font(.headline.bold())
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 12) {
                // PER-based
                impliedPriceBox(
                    method: "PER基準",
                    currentMultiple: target.per,
                    medianMultiple: comparison.medianPER,
                    impliedPrice: comparison.impliedPriceByPER,
                    currentPrice: target.currentPrice,
                    color: .orange
                )

                // PBR-based
                impliedPriceBox(
                    method: "PBR基準",
                    currentMultiple: target.pbr,
                    medianMultiple: comparison.medianPBR,
                    impliedPrice: comparison.impliedPriceByPBR,
                    currentPrice: target.currentPrice,
                    color: .purple
                )
            }

            // Summary text
            HStack(spacing: 4) {
                Image(systemName: "info.circle")
                    .font(.caption)
                Text("同業他社の中央値マルチプルを基準に算出（参考値）")
                    .font(.caption)
            }
            .foregroundColor(.white.opacity(0.5))
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }

    private func impliedPriceBox(
        method: String,
        currentMultiple: Double,
        medianMultiple: Double,
        impliedPrice: Double,
        currentPrice: Double,
        color: Color
    ) -> some View {
        let upside = currentPrice > 0 ? ((impliedPrice - currentPrice) / currentPrice) * 100 : 0
        return VStack(spacing: 6) {
            Text(method)
                .font(.caption.bold())
                .foregroundColor(color)
            Text(impliedPrice.toCurrencyString())
                .font(.title3.bold())
                .foregroundColor(.white)
            HStack(spacing: 3) {
                Image(systemName: upside >= 0 ? "arrow.up" : "arrow.down")
                    .font(.system(size: 9))
                Text(String(format: "%+.1f%%", upside))
                    .font(.caption.bold())
            }
            .foregroundColor(upside >= 0 ? .green : Color(red: 0.9, green: 0.3, blue: 0.3))
            Text("対象: \(String(format: "%.1f", currentMultiple))倍")
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.5))
            Text("中央値: \(String(format: "%.1f", medianMultiple))倍")
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(color.opacity(0.1))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(color.opacity(0.3), lineWidth: 1))
    }

    // MARK: - Metric Selector
    private var metricSelectorCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("指標選択")
                .font(.caption.bold())
                .foregroundColor(.white.opacity(0.6))
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(PeerMetric.allCases) { metric in
                        Button(action: { withAnimation { selectedMetric = metric } }) {
                            Text(metric.rawValue)
                                .font(.caption.bold())
                                .foregroundColor(selectedMetric == metric ? .black : .white.opacity(0.7))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(selectedMetric == metric ? Color.cyan : Color.white.opacity(0.1))
                                .cornerRadius(20)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Chart Card
    private func chartCard(comparison: PeerComparisonSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(selectedMetric.rawValue) 比較")
                .font(.subheadline.bold())
                .foregroundColor(.white)

            let stocks = comparison.allStocks
            let values = stocks.map { metricValue(for: $0, metric: selectedMetric) }
            let maxVal = values.max() ?? 1

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(stocks) { stock in
                    let value = metricValue(for: stock, metric: selectedMetric)
                    let height = maxVal > 0 ? max(CGFloat(value / maxVal) * 140, 4) : 4
                    VStack(spacing: 4) {
                        Text(String(format: "%.1f", value))
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(stock.isTarget ? .cyan : .white.opacity(0.7))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(stock.isTarget ?
                                LinearGradient(colors: [.cyan, .blue], startPoint: .bottom, endPoint: .top) :
                                LinearGradient(colors: [Color.white.opacity(0.4), Color.white.opacity(0.2)], startPoint: .bottom, endPoint: .top)
                            )
                            .frame(height: height)
                        Text(stock.name.prefix(4) + (stock.name.count > 4 ? "..." : ""))
                            .font(.system(size: 9))
                            .foregroundColor(stock.isTarget ? .cyan : .white.opacity(0.6))
                            .lineLimit(1)
                            .frame(width: 40)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 180)

            // Median line annotation
            if let median = medianValue(for: comparison, metric: selectedMetric) {
                HStack(spacing: 4) {
                    Rectangle().fill(Color.yellow.opacity(0.6)).frame(width: 20, height: 1)
                    Text("中央値: \(String(format: "%.1f", median))")
                        .font(.caption2)
                        .foregroundColor(.yellow.opacity(0.8))
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }

    // MARK: - Full Table
    private func fullTableCard(comparison: PeerComparisonSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("詳細比較表")
                .font(.subheadline.bold())
                .foregroundColor(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header
                    tableHeaderRow

                    // Rows
                    ForEach(comparison.allStocks) { stock in
                        tableDataRow(stock: stock)
                        Divider().background(Color.white.opacity(0.1))
                    }

                    // Industry median
                    tableMedianRow(comparison: comparison)
                }
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }

    private var tableHeaderRow: some View {
        HStack(spacing: 0) {
            Text("銘柄").tableHeader(width: 90)
            Text("株価").tableHeader(width: 65)
            Text("PER").tableHeader(width: 50)
            Text("PBR").tableHeader(width: 50)
            Text("EV/EBITDA").tableHeader(width: 70)
            Text("ROE").tableHeader(width: 50)
            Text("営業利益率").tableHeader(width: 65)
            Text("配当利回").tableHeader(width: 60)
        }
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.1))
    }

    private func tableDataRow(stock: PeerStock) -> some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 1) {
                Text(stock.name)
                    .font(.system(size: 11, weight: stock.isTarget ? .bold : .regular))
                    .foregroundColor(stock.isTarget ? .cyan : .white)
                    .lineLimit(1)
                Text(stock.code)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.5))
            }.tableCell(width: 90)

            Text(stock.currentPrice.toCurrencyString()).tableCell(width: 65, isTarget: stock.isTarget)
            Text(stock.per > 0 ? String(format: "%.1f", stock.per) : "N/A").tableCell(width: 50, isTarget: stock.isTarget)
            Text(stock.pbr > 0 ? String(format: "%.2f", stock.pbr) : "N/A").tableCell(width: 50, isTarget: stock.isTarget)
            Text(stock.evEbitda > 0 ? String(format: "%.1f", stock.evEbitda) : "N/A").tableCell(width: 70, isTarget: stock.isTarget)
            Text(stock.roe != 0 ? String(format: "%.1f%%", stock.roe) : "N/A")
                .tableCell(width: 50, isTarget: stock.isTarget, color: stock.roe > 0 ? .white : Color(red: 0.9, green: 0.4, blue: 0.4))
            Text(stock.operatingMargin != 0 ? String(format: "%.1f%%", stock.operatingMargin) : "N/A")
                .tableCell(width: 65, isTarget: stock.isTarget, color: stock.operatingMargin > 0 ? .white : Color(red: 0.9, green: 0.4, blue: 0.4))
            Text(stock.dividendYield > 0 ? String(format: "%.2f%%", stock.dividendYield) : "N/A")
                .tableCell(width: 60, isTarget: stock.isTarget, color: .yellow)
        }
        .padding(.vertical, 8)
        .background(stock.isTarget ? Color.cyan.opacity(0.08) : Color.clear)
    }

    private func tableMedianRow(comparison: PeerComparisonSummary) -> some View {
        let peers = comparison.peers
        return HStack(spacing: 0) {
            Text("業界中央値").tableHeader(width: 90)
            Text("--").tableCell(width: 65)
            Text(String(format: "%.1f", comparison.medianPER)).tableHeader(width: 50)
            Text(String(format: "%.2f", comparison.medianPBR)).tableHeader(width: 50)
            Text(String(format: "%.1f", comparison.medianEVEBITDA)).tableHeader(width: 70)
            Text(String(format: "%.1f%%", median(peers.map(\.roe)))).tableHeader(width: 50)
            Text(String(format: "%.1f%%", median(peers.map(\.operatingMargin)))).tableHeader(width: 65)
            Text(String(format: "%.2f%%", median(peers.map(\.dividendYield)))).tableHeader(width: 60)
        }
        .padding(.vertical, 8)
        .background(Color.yellow.opacity(0.06))
    }

    // MARK: - Helpers
    private func metricValue(for stock: PeerStock, metric: PeerMetric) -> Double {
        switch metric {
        case .per:     return max(stock.per, 0)
        case .pbr:     return max(stock.pbr, 0)
        case .evEbitda: return max(stock.evEbitda, 0)
        case .psr:     return max(stock.psr, 0)
        case .roe:     return stock.roe
        case .margin:  return stock.operatingMargin
        }
    }

    private func medianValue(for comparison: PeerComparisonSummary, metric: PeerMetric) -> Double? {
        switch metric {
        case .per:     return comparison.medianPER
        case .pbr:     return comparison.medianPBR
        case .evEbitda: return comparison.medianEVEBITDA
        default: return nil
        }
    }

    private func median(_ values: [Double]) -> Double {
        let sorted = values.filter { $0 != 0 }.sorted()
        guard !sorted.isEmpty else { return 0 }
        let mid = sorted.count / 2
        return sorted.count % 2 == 0 ? (sorted[mid-1] + sorted[mid]) / 2 : sorted[mid]
    }
}

// MARK: - View Modifiers for table
extension View {
    func tableHeader(width: CGFloat) -> some View {
        self
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.white.opacity(0.6))
            .frame(width: width, alignment: .center)
            .multilineTextAlignment(.center)
    }

    func tableCell(width: CGFloat, isTarget: Bool = false, color: Color = .white) -> some View {
        self
            .font(.system(size: 11, weight: isTarget ? .bold : .regular))
            .foregroundColor(color)
            .frame(width: width, alignment: .center)
            .multilineTextAlignment(.center)
    }
}
