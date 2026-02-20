import SwiftUI

struct ScenarioCard: View {
    let result: DCFResult
    let isExpanded: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerSection

            if isExpanded {
                Divider().background(Color.white.opacity(0.15))
                detailSection
            }
        }
        .background(Color.white.opacity(0.07))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(result.scenario.color.opacity(isExpanded ? 0.5 : 0.2), lineWidth: isExpanded ? 1.5 : 1)
        )
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack(spacing: 14) {
            // Scenario Icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(colors: result.scenario.gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 44, height: 44)
                Image(systemName: result.scenario.icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(result.scenario.rawValue + "シナリオ")
                        .font(.headline.bold())
                        .foregroundColor(.white)
                    Text(result.scenario.description)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.6))
                }

                HStack(spacing: 8) {
                    Text("WACC: \(String(format: "%.2f", result.assumptions.wacc))%")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                    Text("成長率: \(String(format: "%.1f", result.assumptions.revenueGrowthRates.first ?? 0))%")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(result.intrinsicValuePerShare.toCurrencyString())
                    .font(.title3.bold())
                    .foregroundColor(.white)

                // Upside badge
                HStack(spacing: 3) {
                    Image(systemName: result.isUndervalued ? "arrow.up" : "arrow.down")
                        .font(.system(size: 9, weight: .bold))
                    Text(result.upsideText)
                        .font(.caption.bold())
                }
                .foregroundColor(result.isUndervalued ? .green : Color(red: 0.9, green: 0.3, blue: 0.3))
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background((result.isUndervalued ? Color.green : Color(red: 0.9, green: 0.3, blue: 0.3)).opacity(0.15))
                .cornerRadius(6)

                Text(result.valuationLabel)
                    .font(.caption2.bold())
                    .foregroundColor(result.valuationColor)
            }

            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                .font(.caption)
                .foregroundColor(.white.opacity(0.4))
        }
        .padding(14)
    }

    // MARK: - Detail Section
    private var detailSection: some View {
        VStack(spacing: 12) {
            // Price comparison
            HStack(spacing: 0) {
                priceColumn("現在株価", value: result.currentPrice, color: .white)
                Image(systemName: result.isUndervalued ? "arrow.right" : "arrow.left")
                    .foregroundColor(.white.opacity(0.3))
                    .padding(.horizontal, 8)
                priceColumn("理論株価", value: result.intrinsicValuePerShare, color: result.scenario.color)
            }
            .padding(12)
            .background(Color.white.opacity(0.05))
            .cornerRadius(10)

            // Key assumptions
            VStack(spacing: 8) {
                Text("主な仮定")
                    .font(.caption.bold())
                    .foregroundColor(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .leading)

                let a = result.assumptions
                assumptionRow("売上成長率 (1年目)", value: "\(String(format: "%.1f", a.revenueGrowthRates.first ?? 0))%")
                assumptionRow("売上成長率 (5年目)", value: "\(String(format: "%.1f", a.revenueGrowthRates.prefix(5).last ?? 0))%")
                assumptionRow("営業利益率", value: "\(String(format: "%.1f", a.operatingMargin))%")
                assumptionRow("WACC", value: "\(String(format: "%.2f", a.wacc))%")
                assumptionRow("ターミナル成長率", value: "\(String(format: "%.1f", a.terminalGrowthRate))%")
                assumptionRow("予測期間", value: "\(a.projectionYears)年")
            }

            // Value breakdown
            VStack(spacing: 8) {
                Text("バリュエーション内訳")
                    .font(.caption.bold())
                    .foregroundColor(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .leading)

                let tvPct = result.enterpriseValue > 0 ? result.pvTerminalValue / result.enterpriseValue * 100 : 0
                assumptionRow("予測FCFの現在価値", value: (result.enterpriseValue - result.pvTerminalValue).toMillionsString())
                assumptionRow("ターミナルバリュー(現在価値)", value: result.pvTerminalValue.toMillionsString())
                assumptionRow("TVの企業価値比率", value: String(format: "%.1f%%", tvPct))
                assumptionRow("企業価値 (EV)", value: result.enterpriseValue.toMillionsString())
                assumptionRow("株主価値", value: result.equityValue.toMillionsString())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func priceColumn(_ label: String, value: Double, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
            Text(value.toCurrencyString())
                .font(.title3.bold())
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
    }

    private func assumptionRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.white.opacity(0.6))
            Spacer()
            Text(value)
                .font(.caption.bold())
                .foregroundColor(.white)
        }
        .padding(.vertical, 2)
    }
}
