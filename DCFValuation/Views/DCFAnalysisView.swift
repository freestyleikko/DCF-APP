import SwiftUI
import Charts

struct DCFAnalysisView: View {
    @ObservedObject var viewModel: DCFViewModel
    @State private var expandedScenario: ScenarioType? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Price Summary Card
                priceSummaryCard

                // 3 Scenario Cards
                VStack(spacing: 12) {
                    ForEach(viewModel.dcfResults) { result in
                        ScenarioCard(
                            result: result,
                            isExpanded: expandedScenario == result.scenario
                        )
                        .onTapGesture {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                expandedScenario = expandedScenario == result.scenario ? nil : result.scenario
                            }
                        }
                    }
                }

                // FCF Projection Chart (Base Scenario)
                if let base = viewModel.baseResult, !base.projectedFCF.isEmpty {
                    fcfProjectionChart(result: base)
                }

                // Industry adjustment note
                if let adj = viewModel.industryAdj {
                    industryAdjCard(adj: adj)
                }

                // WACC Detail (Base)
                if let base = viewModel.baseResult {
                    waccDetailCard(result: base)
                }
            }
            .padding(16)
        }
        .background(Color(red: 0.07, green: 0.10, blue: 0.18))
    }

    // MARK: - Price Summary Card
    private var priceSummaryCard: some View {
        guard let stock = viewModel.stockModel,
              let base = viewModel.baseResult,
              let opt = viewModel.optimisticResult,
              let pes = viewModel.pessimisticResult else {
            return AnyView(EmptyView())
        }

        return AnyView(
            VStack(spacing: 16) {
                Text("理論株価サマリー")
                    .font(.headline.bold())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)

                // Current vs Base
                HStack(spacing: 20) {
                    VStack(spacing: 4) {
                        Text("現在株価")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.6))
                        Text(stock.info.currentPrice.toCurrencyString())
                            .font(.title3.bold())
                            .foregroundColor(.white)
                    }
                    Image(systemName: "arrow.left.arrow.right")
                        .foregroundColor(.white.opacity(0.4))
                    VStack(spacing: 4) {
                        Text("理論株価 (普通)")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.6))
                        Text(base.intrinsicValuePerShare.toCurrencyString())
                            .font(.title3.bold())
                            .foregroundColor(base.valuationColor)
                    }
                }

                // Range slider visualization
                VStack(alignment: .leading, spacing: 8) {
                    Text("理論株価レンジ")
                        .font(.caption.bold())
                        .foregroundColor(.white.opacity(0.6))

                    PriceRangeView(
                        minPrice: pes.intrinsicValuePerShare,
                        basePrice: base.intrinsicValuePerShare,
                        maxPrice: opt.intrinsicValuePerShare,
                        currentPrice: stock.info.currentPrice
                    )
                }

                // 3-column upside summary
                HStack(spacing: 0) {
                    ForEach(viewModel.dcfResults) { result in
                        VStack(spacing: 4) {
                            HStack(spacing: 4) {
                                Image(systemName: result.scenario.icon)
                                    .font(.caption2)
                                Text(result.scenario.rawValue)
                                    .font(.caption.bold())
                            }
                            .foregroundColor(result.scenario.color)
                            Text(result.intrinsicValuePerShare.toCurrencyString())
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                            Text(result.upsideText)
                                .font(.caption.bold())
                                .foregroundColor(result.isUndervalued ? .green : Color(red: 0.9, green: 0.3, blue: 0.3))
                                .padding(.horizontal, 8).padding(.vertical, 2)
                                .background((result.isUndervalued ? Color.green : Color(red: 0.9, green: 0.3, blue: 0.3)).opacity(0.15))
                                .cornerRadius(4)
                        }
                        .frame(maxWidth: .infinity)
                        if result.scenario != .pessimistic {
                            Divider().background(Color.white.opacity(0.15)).frame(height: 40)
                        }
                    }
                }
            }
            .padding(16)
            .background(Color.white.opacity(0.07))
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.12), lineWidth: 1))
        )
    }

    // MARK: - FCF Projection Chart
    private func fcfProjectionChart(result: DCFResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("FCF予測（普通シナリオ）", systemImage: "chart.xyaxis.line")
                .font(.subheadline.bold())
                .foregroundColor(.white)

            if #available(iOS 16.0, *) {
                Chart {
                    ForEach(Array(result.projectedFCF.prefix(10).enumerated()), id: \.offset) { year, fcf in
                        BarMark(
                            x: .value("年", "Y+\(year + 1)"),
                            y: .value("FCF", fcf / 1000)
                        )
                        .foregroundStyle(
                            LinearGradient(colors: [.cyan, .blue], startPoint: .bottom, endPoint: .top)
                        )
                        .cornerRadius(4)
                    }
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel().foregroundStyle(.white.opacity(0.6))
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel().foregroundStyle(.white.opacity(0.6))
                        AxisGridLine().foregroundStyle(.white.opacity(0.1))
                    }
                }
                .chartYAxisLabel("FCF (十億円)", position: .leading)
                .frame(height: 160)
            } else {
                // Fallback for iOS 15
                HStack(alignment: .bottom, spacing: 6) {
                    let maxVal = result.projectedFCF.prefix(10).map(abs).max() ?? 1
                    ForEach(Array(result.projectedFCF.prefix(10).enumerated()), id: \.offset) { year, fcf in
                        VStack(spacing: 4) {
                            let h = max((abs(fcf) / maxVal) * 120, 4)
                            RoundedRectangle(cornerRadius: 4)
                                .fill(LinearGradient(colors: [.cyan, .blue], startPoint: .bottom, endPoint: .top))
                                .frame(height: h)
                            Text("Y+\(year+1)")
                                .font(.system(size: 9))
                                .foregroundColor(.white.opacity(0.5))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 140)
            }

            HStack {
                Text("ターミナルバリュー: \(result.pvTerminalValue.toMillionsString())")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                Spacer()
                Text("企業価値: \(result.enterpriseValue.toMillionsString())")
                    .font(.caption)
                    .foregroundColor(.cyan)
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }

    // MARK: - Industry Adjustment Card
    private func industryAdjCard(adj: IndustryAdjustment) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("業界トレンド調整（\(adj.sectorName)）", systemImage: "building.2.crop.circle")
                .font(.subheadline.bold())
                .foregroundColor(.white)

            HStack(spacing: 12) {
                adjPill("成長率調整", value: adj.growthAdjustment, unit: "%")
                adjPill("WACC調整", value: adj.waccAdjustment, unit: "%")
                adjPill("TG率", value: adj.terminalGrowthRate, unit: "%", isAbsolute: true)
            }

            Text(adj.industryOutlook)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
                .padding(8)
                .background(Color.white.opacity(0.06))
                .cornerRadius(8)
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }

    private func adjPill(_ label: String, value: Double, unit: String, isAbsolute: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.5))
            let sign = isAbsolute ? "" : (value >= 0 ? "+" : "")
            Text("\(sign)\(String(format: "%.1f", value))\(unit)")
                .font(.caption.bold())
                .foregroundColor(isAbsolute ? .white : (value >= 0 ? .green : Color(red: 0.9, green: 0.3, blue: 0.3)))
        }
        .frame(maxWidth: .infinity)
        .padding(8)
        .background(Color.white.opacity(0.06))
        .cornerRadius(8)
    }

    // MARK: - WACC Detail Card
    private func waccDetailCard(result: DCFResult) -> some View {
        let a = result.assumptions
        return VStack(alignment: .leading, spacing: 12) {
            Label("WACC 計算内訳（普通シナリオ）", systemImage: "percent")
                .font(.subheadline.bold())
                .foregroundColor(.white)

            VStack(spacing: 6) {
                MetricRow(label: "無リスク金利 (Rf)", value: "\(String(format: "%.1f", a.riskFreeRate))%")
                MetricRow(label: "エクイティリスクプレミアム", value: "\(String(format: "%.1f", a.equityRiskPremium))%")
                MetricRow(label: "負債コスト (Kd)", value: "\(String(format: "%.1f", a.costOfDebt))%")
                MetricRow(label: "WACC (加重平均資本コスト)", value: "\(String(format: "%.2f", a.wacc))%", highlight: true)
                MetricRow(label: "ターミナル成長率 (g)", value: "\(String(format: "%.1f", a.terminalGrowthRate))%")
                MetricRow(label: "予測期間", value: "\(a.projectionYears)年")
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
    }
}

// MARK: - Price Range View
struct PriceRangeView: View {
    let minPrice: Double
    let basePrice: Double
    let maxPrice: Double
    let currentPrice: Double

    var body: some View {
        GeometryReader { geo in
            let range = maxPrice - minPrice
            guard range > 0 else { return AnyView(EmptyView()) }

            let currentX = CGFloat((currentPrice - minPrice) / range) * geo.size.width
            let baseX = CGFloat((basePrice - minPrice) / range) * geo.size.width

            return AnyView(
                ZStack(alignment: .leading) {
                    // Track
                    RoundedRectangle(cornerRadius: 4)
                        .fill(
                            LinearGradient(
                                colors: [Color(red: 0.9, green: 0.3, blue: 0.3), .blue, .green],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .frame(height: 8)
                        .opacity(0.6)

                    // Current price marker
                    VStack(spacing: 2) {
                        Triangle()
                            .fill(Color.white)
                            .frame(width: 10, height: 7)
                        Text("現在")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.white)
                    }
                    .offset(x: max(min(currentX - 5, geo.size.width - 30), 0), y: -20)

                    // Base price marker
                    VStack(spacing: 2) {
                        Capsule()
                            .fill(Color.cyan)
                            .frame(width: 3, height: 16)
                        Text("普通")
                            .font(.system(size: 8))
                            .foregroundColor(.cyan)
                    }
                    .offset(x: max(min(baseX - 1.5, geo.size.width - 24), 0), y: -4)
                }
                .padding(.top, 24)
            )
        }
        .frame(height: 50)
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
