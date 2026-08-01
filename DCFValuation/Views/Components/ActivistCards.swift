import SwiftUI

// MARK: - ファンド別カード
struct ActivistFundCard: View {
    let aggregate: FundAggregate
    let isExpanded: Bool
    let onToggle: () -> Void
    var onAnalyze: ((String) -> Void)?

    var body: some View {
        VStack(spacing: 0) {
            // ヘッダー
            Button(action: onToggle) {
                VStack(spacing: 10) {
                    HStack(alignment: .top, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(aggregate.fund.name)
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                                .multilineTextAlignment(.leading)

                            HStack(spacing: 6) {
                                Text(aggregate.fund.category.shortName)
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(aggregate.fund.category.color)
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(aggregate.fund.category.color.opacity(0.15))
                                    .cornerRadius(4)
                                Text(aggregate.fund.displayCountry)
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.5))
                                Text("\(aggregate.holdingCount)銘柄")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.5))
                            }
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 3) {
                            Text((aggregate.totalUnrealizedPL).toSignedMillionsString())
                                .font(.subheadline.bold())
                                .foregroundColor(aggregate.isGain ? .dcfPositive : .dcfNegative)
                            Text((aggregate.unrealizedPLPercent).toSignedPercentString())
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white.opacity(0.5))
                        }

                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.4))
                    }

                    HStack(spacing: 0) {
                        columnStat("投資額", aggregate.totalCost.toMillionsString(), .white)
                        Divider().background(Color.white.opacity(0.15)).frame(height: 26)
                        columnStat("評価額", aggregate.totalMarketValue.toMillionsString(), .cyan)
                        Divider().background(Color.white.opacity(0.15)).frame(height: 26)
                        columnStat("含み益", (aggregate.totalGain).toSignedMillionsString(), .dcfPositive)
                        Divider().background(Color.white.opacity(0.15)).frame(height: 26)
                        columnStat("含み損", (aggregate.totalLoss).toSignedMillionsString(), .dcfNegative)
                    }
                }
                .padding(14)
            }

            // 保有明細
            if isExpanded {
                VStack(spacing: 0) {
                    Divider().background(Color.white.opacity(0.12))

                    Text(aggregate.fund.strategyNote)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.55))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .padding(.top, 10)

                    VStack(spacing: 8) {
                        ForEach(aggregate.sortedValuations) { valuation in
                            ActivistHoldingRow(valuation: valuation, onAnalyze: onAnalyze)
                        }
                    }
                    .padding(14)
                }
            }
        }
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.dcfBorder, lineWidth: 1))
    }

    private func columnStat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.45))
            Text(value)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 保有明細行（1ファンド × 1銘柄）
struct ActivistHoldingRow: View {
    let valuation: HoldingValuation
    var onAnalyze: ((String) -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text(valuation.holding.code)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.cyan)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.cyan.opacity(0.15))
                    .cornerRadius(4)

                VStack(alignment: .leading, spacing: 1) {
                    Text(valuation.holding.name)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text("\(valuation.holding.sector) ・ 保有\(String(format: "%.1f", valuation.holding.ownershipRatio))%")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.45))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text(valuation.plSignedText)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(valuation.plColor)
                    Text(valuation.plPercentText)
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                }

                if let onAnalyze {
                    Button {
                        onAnalyze(valuation.holding.code)
                    } label: {
                        Image(systemName: "waveform.path.ecg.rectangle")
                            .font(.system(size: 13))
                            .foregroundColor(.cyan)
                    }
                }
            }

            HStack(spacing: 6) {
                detailChip("取得単価", "¥\(String(format: "%.0f", valuation.holding.averageCost))\(valuation.holding.isCostEstimated ? "*" : "")")
                detailChip("現在値", "¥\(String(format: "%.0f", valuation.currentPrice))\(valuation.isLivePrice ? "" : "†")")
                detailChip("投資額", valuation.costBasis.toMillionsString())
                detailChip("評価額", valuation.marketValue.toMillionsString())
            }

            if !valuation.holding.note.isEmpty {
                Text("提案: \(valuation.holding.note)")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text("報告: \(valuation.holding.reportDate)（\(valuation.holding.reportType)）")
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.35))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(Color.white.opacity(0.05))
        .cornerRadius(10)
    }

    private func detailChip(_ label: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.system(size: 8))
                .foregroundColor(.white.opacity(0.4))
            Text(value)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.05))
        .cornerRadius(6)
    }
}

// MARK: - 銘柄別行
struct ActivistStockRow: View {
    let stock: StockAggregate
    var onAnalyze: ((String) -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text(stock.code)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.cyan)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Color.cyan.opacity(0.15))
                    .cornerRadius(4)

                VStack(alignment: .leading, spacing: 1) {
                    Text(stock.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text("\(stock.sector) ・ 合計保有\(String(format: "%.1f", stock.totalOwnershipRatio))%")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.45))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text((stock.totalUnrealizedPL).toSignedMillionsString())
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(stock.isGain ? .dcfPositive : .dcfNegative)
                    Text((stock.unrealizedPLPercent).toSignedPercentString())
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                }

                if let onAnalyze {
                    Button {
                        onAnalyze(stock.code)
                    } label: {
                        Image(systemName: "waveform.path.ecg.rectangle")
                            .font(.system(size: 14))
                            .foregroundColor(.cyan)
                    }
                }
            }

            HStack(spacing: 6) {
                chip("投資額", stock.totalCost.toMillionsString())
                chip("評価額", stock.totalMarketValue.toMillionsString())
                chip("平均取得", "¥\(String(format: "%.0f", stock.weightedAverageCost))")
                chip("現在値", "¥\(String(format: "%.0f", stock.currentPrice))")
            }

            if stock.valuations.count > 1 {
                Text("保有ファンド: \(stock.fundNames.joined(separator: " / "))")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else if let name = stock.fundNames.first {
                Text(name)
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dcfBorder, lineWidth: 1))
    }

    private func chip(_ label: String, _ value: String) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.system(size: 8))
                .foregroundColor(.white.opacity(0.4))
            Text(value)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.05))
        .cornerRadius(6)
    }
}

// MARK: - 業種別行
struct ActivistSectorRow: View {
    let sector: SectorAggregate
    let totalCost: Double

    private var share: Double {
        guard totalCost > 0 else { return 0 }
        return sector.totalCost / totalCost
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(sector.sector)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Text("\(sector.holdingCount)銘柄 ・ \(sector.fundCount)ファンド")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.45))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text((sector.totalUnrealizedPL).toSignedMillionsString())
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(sector.isGain ? .dcfPositive : .dcfNegative)
                    Text((sector.unrealizedPLPercent).toSignedPercentString())
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.5))
                }
            }

            // 投資額シェアバー
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.white.opacity(0.1))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(geo.size.width * share, 2))
                }
            }
            .frame(height: 6)

            HStack {
                Text("投資額 \(sector.totalCost.toMillionsString())")
                Spacer()
                Text("評価額 \(sector.totalMarketValue.toMillionsString())")
                Spacer()
                Text("構成比 \(String(format: "%.1f", share * 100))%")
            }
            .font(.system(size: 10))
            .foregroundColor(.white.opacity(0.6))
        }
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dcfBorder, lineWidth: 1))
    }
}
