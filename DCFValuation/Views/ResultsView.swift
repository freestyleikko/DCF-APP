import SwiftUI

struct ResultsView: View {
    @ObservedObject var viewModel: DCFViewModel
    @State private var selectedTab: Int = 0

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.10, blue: 0.18).ignoresSafeArea()

            VStack(spacing: 0) {
                // Header: Stock Info
                stockHeader

                // Tab Selector
                tabSelector

                // Tab Content
                TabView(selection: $selectedTab) {
                    DCFAnalysisView(viewModel: viewModel)
                        .tag(0)
                    PeerComparisonView(viewModel: viewModel)
                        .tag(1)
                    FinancialsView(viewModel: viewModel)
                        .tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.25), value: selectedTab)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { viewModel.reset() }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("検索")
                    }
                    .foregroundColor(.cyan)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {}) {
                    Image(systemName: "square.and.arrow.up")
                        .foregroundColor(.cyan)
                }
            }
        }
    }

    // MARK: - Stock Header
    private var stockHeader: some View {
        guard let stock = viewModel.stockModel else { return AnyView(EmptyView()) }
        return AnyView(
            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(stock.info.name.isEmpty ? stock.info.code : stock.info.name)
                            .font(.title3.bold())
                            .foregroundColor(.white)
                            .lineLimit(1)

                        HStack(spacing: 8) {
                            Text(stock.info.code)
                                .font(.caption.bold())
                                .foregroundColor(.cyan)
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Color.cyan.opacity(0.15))
                                .cornerRadius(6)
                            Text(stock.info.sector.isEmpty ? stock.info.exchange : stock.info.sector)
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(stock.info.currentPrice.toCurrencyString())
                            .font(.title2.bold())
                            .foregroundColor(.white)
                        HStack(spacing: 4) {
                            Image(systemName: stock.info.priceChange >= 0 ? "arrow.up" : "arrow.down")
                                .font(.caption2)
                            Text("\(stock.info.priceChange >= 0 ? "+" : "")\(String(format: "%.0f", stock.info.priceChange)) (\(String(format: "%.2f", stock.info.priceChangePercent))%)")
                                .font(.caption)
                        }
                        .foregroundColor(stock.info.priceChange >= 0 ? .green : Color(red: 0.9, green: 0.3, blue: 0.3))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(Color(red: 0.10, green: 0.14, blue: 0.25))

                // Quick metrics strip
                HStack(spacing: 0) {
                    quickMetric("PER", value: stock.info.per > 0 ? String(format: "%.1f倍", stock.info.per) : "N/A")
                    Divider().background(Color.white.opacity(0.15)).frame(height: 30)
                    quickMetric("PBR", value: stock.info.pbr > 0 ? String(format: "%.2f倍", stock.info.pbr) : "N/A")
                    Divider().background(Color.white.opacity(0.15)).frame(height: 30)
                    quickMetric("配当", value: stock.info.dividendYield > 0 ? String(format: "%.2f%%", stock.info.dividendYield) : "N/A")
                    Divider().background(Color.white.opacity(0.15)).frame(height: 30)
                    quickMetric("ROE", value: stock.info.roe != 0 ? String(format: "%.1f%%", stock.info.roe) : "N/A")
                }
                .padding(.vertical, 10)
                .background(Color(red: 0.08, green: 0.12, blue: 0.22))
            }
        )
    }

    private func quickMetric(_ label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Tab Selector
    private var tabSelector: some View {
        HStack(spacing: 0) {
            tabButton("DCF分析", icon: "function", index: 0)
            tabButton("同業他社", icon: "chart.bar.doc.horizontal", index: 1)
            tabButton("財務データ", icon: "tablecells", index: 2)
        }
        .background(Color(red: 0.08, green: 0.12, blue: 0.22))
    }

    private func tabButton(_ title: String, icon: String, index: Int) -> some View {
        Button(action: { withAnimation { selectedTab = index } }) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(selectedTab == index ? .cyan : .white.opacity(0.5))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                selectedTab == index ?
                    Color.cyan.opacity(0.1) : Color.clear
            )
            .overlay(
                Rectangle()
                    .frame(height: 2)
                    .foregroundColor(selectedTab == index ? .cyan : .clear),
                alignment: .bottom
            )
        }
    }
}

// MARK: - Financials View
struct FinancialsView: View {
    @ObservedObject var viewModel: DCFViewModel

    var body: some View {
        ScrollView {
            guard let stock = viewModel.stockModel else { return AnyView(EmptyView()) }
            return AnyView(
                VStack(spacing: 16) {
                    // Revenue trend
                    if !stock.financial.revenue.isEmpty {
                        financialSection(
                            title: "売上高推移 (百万円)",
                            icon: "chart.line.uptrend.xyaxis",
                            values: stock.financial.revenue,
                            isPositiveBetter: true
                        )
                    }
                    if !stock.financial.operatingIncome.isEmpty {
                        financialSection(
                            title: "営業利益推移 (百万円)",
                            icon: "arrow.up.right.circle",
                            values: stock.financial.operatingIncome,
                            isPositiveBetter: true
                        )
                    }
                    if !stock.financial.freeCashFlow.isEmpty {
                        financialSection(
                            title: "FCF推移 (百万円)",
                            icon: "dollarsign.circle",
                            values: stock.financial.freeCashFlow,
                            isPositiveBetter: true
                        )
                    }

                    // Balance sheet
                    VStack(alignment: .leading, spacing: 12) {
                        Label("貸借対照表サマリー", systemImage: "building.columns")
                            .font(.headline.bold())
                            .foregroundColor(.white)

                        MetricRow(label: "総資産", value: stock.financial.totalAssets.toMillionsString(), highlight: false)
                        MetricRow(label: "純資産", value: stock.financial.equity.toMillionsString(), highlight: false)
                        MetricRow(label: "有利子負債", value: stock.financial.totalDebt.toMillionsString(), highlight: false)
                        MetricRow(label: "現金・現金同等物", value: stock.financial.cash.toMillionsString(), highlight: false)
                        MetricRow(label: "純有利子負債", value: stock.financial.netDebt.toMillionsString(),
                                  highlight: stock.financial.netDebt < 0,
                                  highlightColor: .green)
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.06))
                    .cornerRadius(16)

                    // Industry outlook
                    if let adj = viewModel.industryAdj {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("業界見通し（\(adj.sectorName)）", systemImage: "binoculars")
                                .font(.headline.bold())
                                .foregroundColor(.white)

                            Text(adj.industryOutlook)
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.85))

                            HStack(alignment: .top, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("主なリスク")
                                        .font(.caption.bold())
                                        .foregroundColor(Color(red: 0.9, green: 0.4, blue: 0.4))
                                    ForEach(adj.keyRisks, id: \.self) { risk in
                                        Label(risk, systemImage: "exclamationmark.triangle.fill")
                                            .font(.caption)
                                            .foregroundColor(.white.opacity(0.7))
                                    }
                                }
                                Divider().background(Color.white.opacity(0.2))
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("主な機会")
                                        .font(.caption.bold())
                                        .foregroundColor(.green)
                                    ForEach(adj.keyOpportunities, id: \.self) { opp in
                                        Label(opp, systemImage: "star.fill")
                                            .font(.caption)
                                            .foregroundColor(.white.opacity(0.7))
                                    }
                                }
                            }
                        }
                        .padding(16)
                        .background(Color.white.opacity(0.06))
                        .cornerRadius(16)
                    }
                }
                .padding(16)
            )
        }
        .background(Color(red: 0.07, green: 0.10, blue: 0.18))
    }

    private func financialSection(title: String, icon: String, values: [Double], isPositiveBetter: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.subheadline.bold())
                .foregroundColor(.white)

            HStack(alignment: .bottom, spacing: 8) {
                let maxVal = values.map(abs).max() ?? 1
                ForEach(Array(values.prefix(5).reversed().enumerated()), id: \.offset) { idx, value in
                    VStack(spacing: 4) {
                        let height = max((abs(value) / maxVal) * 80, 4)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(barColor(value: value, isPositiveBetter: isPositiveBetter))
                            .frame(width: 36, height: height)
                        Text(compactNumber(value))
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 100)
        }
        .padding(16)
        .background(Color.white.opacity(0.06))
        .cornerRadius(16)
    }

    private func barColor(value: Double, isPositiveBetter: Bool) -> Color {
        if value >= 0 { return isPositiveBetter ? .cyan : Color(red: 0.9, green: 0.3, blue: 0.3) }
        return isPositiveBetter ? Color(red: 0.9, green: 0.3, blue: 0.3) : .cyan
    }

    private func compactNumber(_ value: Double) -> String {
        let abs = Swift.abs(value)
        let sign = value < 0 ? "-" : ""
        if abs >= 1_000_000 { return "\(sign)\(String(format: "%.0f", abs/1_000_000))T" }
        if abs >= 1_000 { return "\(sign)\(String(format: "%.0f", abs/1_000))B" }
        return "\(sign)\(String(format: "%.0f", abs))M"
    }
}
