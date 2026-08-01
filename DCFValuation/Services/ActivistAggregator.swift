import Foundation

// MARK: - Activist Aggregator
///
/// アクティビストの保有明細に現在株価を突き合わせて、
/// 投資額（取得原価）・現在評価額・含み損益をファンド別／銘柄別／業種別に集計する。
///
/// 計算式:
/// ```
/// 投資額（取得原価） = 保有株数 × 平均取得単価
/// 現在評価額         = 保有株数 × 現在株価
/// 含み損益           = 現在評価額 - 投資額
/// 含み損益率         = 含み損益 / 投資額 × 100
/// ```
/// 金額はすべて百万円単位で保持する（アプリ内の他の財務数値と単位を揃えるため）。
struct ActivistAggregator {

    /// 保有明細 + 株価 → 全体集計
    /// - Parameters:
    ///   - dataSet: 保有明細データセット
    ///   - livePrices: API から取得できた現在株価 [証券コード: 株価]。取得できなかった銘柄は参考株価を使用
    static func aggregate(dataSet: ActivistDataSet,
                          livePrices: [String: Double] = [:]) -> ActivistAggregate {

        let fundsById = Dictionary(uniqueKeysWithValues: dataSet.funds.map { ($0.id, $0) })
        let holdings = dataSet.validatedHoldings

        // 1. 各保有を時価評価
        let valuations: [HoldingValuation] = holdings.compactMap { holding in
            guard let fund = fundsById[holding.fundId] else { return nil }
            let live = livePrices[holding.code]
            let price = (live ?? 0) > 0 ? live! : holding.referencePrice
            return HoldingValuation(
                holding: holding,
                fund: fund,
                currentPrice: price,
                isLivePrice: (live ?? 0) > 0
            )
        }

        // 2. ファンド別集計（評価額の大きい順）
        let fundAggregates: [FundAggregate] = dataSet.funds.compactMap { fund in
            let items = valuations.filter { $0.fund.id == fund.id }
            guard !items.isEmpty else { return nil }
            return FundAggregate(fund: fund, valuations: items)
        }.sorted { $0.totalMarketValue > $1.totalMarketValue }

        // 3. 銘柄別集計（複数ファンドが同一銘柄を保有する場合は合算）
        let stockAggregates: [StockAggregate] = Dictionary(grouping: valuations, by: { $0.holding.code })
            .map { code, items in
                StockAggregate(
                    code: code,
                    name: items.first?.holding.name ?? code,
                    sector: items.first?.holding.sector ?? "-",
                    valuations: items
                )
            }
            .sorted { $0.totalMarketValue > $1.totalMarketValue }

        // 4. 業種別集計
        let sectorAggregates: [SectorAggregate] = Dictionary(grouping: valuations, by: { $0.holding.sector })
            .map { sector, items in SectorAggregate(sector: sector, valuations: items) }
            .sorted { $0.totalMarketValue > $1.totalMarketValue }

        return ActivistAggregate(
            funds: fundAggregates,
            stocks: stockAggregates,
            sectors: sectorAggregates,
            dataAsOf: dataSet.dataAsOf,
            pricedAt: Date(),
            livePriceCount: valuations.filter { $0.isLivePrice }.count,
            priceRequestCount: valuations.count
        )
    }

    // MARK: - Sorting
    static func sortedFunds(_ funds: [FundAggregate], by order: ActivistSortOrder) -> [FundAggregate] {
        switch order {
        case .marketValue:  return funds.sorted { $0.totalMarketValue > $1.totalMarketValue }
        case .unrealizedPL: return funds.sorted { $0.totalUnrealizedPL > $1.totalUnrealizedPL }
        case .plPercent:    return funds.sorted { $0.unrealizedPLPercent > $1.unrealizedPLPercent }
        case .cost:         return funds.sorted { $0.totalCost > $1.totalCost }
        }
    }

    static func sortedStocks(_ stocks: [StockAggregate], by order: ActivistSortOrder) -> [StockAggregate] {
        switch order {
        case .marketValue:  return stocks.sorted { $0.totalMarketValue > $1.totalMarketValue }
        case .unrealizedPL: return stocks.sorted { $0.totalUnrealizedPL > $1.totalUnrealizedPL }
        case .plPercent:    return stocks.sorted { $0.unrealizedPLPercent > $1.unrealizedPLPercent }
        case .cost:         return stocks.sorted { $0.totalCost > $1.totalCost }
        }
    }

    static func sortedSectors(_ sectors: [SectorAggregate], by order: ActivistSortOrder) -> [SectorAggregate] {
        switch order {
        case .marketValue:  return sectors.sorted { $0.totalMarketValue > $1.totalMarketValue }
        case .unrealizedPL: return sectors.sorted { $0.totalUnrealizedPL > $1.totalUnrealizedPL }
        case .plPercent:    return sectors.sorted { $0.unrealizedPLPercent > $1.unrealizedPLPercent }
        case .cost:         return sectors.sorted { $0.totalCost > $1.totalCost }
        }
    }

    // MARK: - CSV Export (共有用)
    static func csv(from aggregate: ActivistAggregate) -> String {
        var lines: [String] = [
            "ファンド,拠点,区分,証券コード,銘柄名,業種,保有株数,保有割合(%),平均取得単価(円),現在株価(円),投資額(百万円),評価額(百万円),含み損益(百万円),含み損益率(%),報告日"
        ]
        for fund in aggregate.funds {
            for v in fund.sortedValuations {
                let row = [
                    escape(v.fund.name),
                    escape(v.fund.displayCountry),
                    escape(v.fund.category.rawValue),
                    v.holding.code,
                    escape(v.holding.name),
                    escape(v.holding.sector),
                    String(format: "%.0f", v.holding.shares),
                    String(format: "%.2f", v.holding.ownershipRatio),
                    String(format: "%.1f", v.holding.averageCost),
                    String(format: "%.1f", v.currentPrice),
                    String(format: "%.1f", v.costBasis),
                    String(format: "%.1f", v.marketValue),
                    String(format: "%.1f", v.unrealizedPL),
                    String(format: "%.2f", v.unrealizedPLPercent),
                    v.holding.reportDate
                ].joined(separator: ",")
                lines.append(row)
            }
        }
        lines.append("")
        lines.append("合計,,,,,,,,,,\(String(format: "%.1f", aggregate.totalCost)),\(String(format: "%.1f", aggregate.totalMarketValue)),\(String(format: "%.1f", aggregate.totalUnrealizedPL)),\(String(format: "%.2f", aggregate.unrealizedPLPercent)),\(aggregate.dataAsOf)")
        lines.append("含み益合計,,,,,,,,,,,,\(String(format: "%.1f", aggregate.totalGain)),,")
        lines.append("含み損合計,,,,,,,,,,,,\(String(format: "%.1f", aggregate.totalLoss)),,")
        return lines.joined(separator: "\n")
    }

    private static func escape(_ value: String) -> String {
        value.contains(",") ? "\"\(value)\"" : value
    }
}
