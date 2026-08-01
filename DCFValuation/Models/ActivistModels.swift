import Foundation
import SwiftUI

// MARK: - 含み損益の表示フォーマット
extension Double {
    /// 符号付きの金額表示（百万円単位の値を +1.2兆円 / -340億円 のように表示）
    func toSignedMillionsString() -> String {
        if self == 0 { return "±0" }
        let sign = self > 0 ? "+" : "-"
        return "\(sign)\(abs(self).toMillionsString())"
    }

    /// 符号付きのパーセント表示
    func toSignedPercentString(decimals: Int = 1) -> String {
        let sign = self >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.\(decimals)f%%", self))"
    }
}

// MARK: - Activist Category
enum ActivistCategory: String, Codable, CaseIterable, Identifiable {
    case overseas = "海外アクティビスト"
    case domestic = "国内アクティビスト"
    case engagement = "エンゲージメント型"

    var id: String { rawValue }

    var shortName: String {
        switch self {
        case .overseas:   return "海外"
        case .domestic:   return "国内"
        case .engagement: return "エンゲージ"
        }
    }

    var color: Color {
        switch self {
        case .overseas:   return .cyan
        case .domestic:   return .orange
        case .engagement: return .purple
        }
    }
}

// MARK: - Activist Holding (1ファンド × 1銘柄の保有)
/// 大量保有報告書（5%ルール）ベースの保有明細。
/// `averageCost` は報告書の取得資金・取得期間の株価水準から推定した平均取得単価。
struct ActivistHolding: Identifiable, Codable, Hashable {
    var fundId: String          // 保有ファンドID
    var code: String            // 証券コード
    var name: String            // 銘柄名
    var sector: String          // 業種（東証33業種ベース）
    var shares: Double          // 保有株数（株）
    var ownershipRatio: Double  // 保有割合（%）
    var averageCost: Double     // 平均取得単価（円）
    var referencePrice: Double  // 参考株価（API取得失敗時のフォールバック, 円）
    var reportDate: String      // 直近報告書の提出日 (yyyy-MM-dd)
    var reportType: String      // 大量保有報告書 / 変更報告書 など
    var isCostEstimated: Bool   // 平均取得単価が推定値かどうか
    var note: String            // 提案内容・エンゲージメント概要

    var id: String { "\(fundId)_\(code)" }

    /// 取得原価（百万円）
    var costBasis: Double { shares * averageCost / 1_000_000 }
}

// MARK: - Activist Fund
struct ActivistFund: Identifiable, Codable, Hashable {
    var id: String              // "elliott" 等
    var name: String            // 日本語名
    var nameEn: String          // 英語名
    var baseCountry: String     // 拠点
    var category: ActivistCategory
    var strategyNote: String    // 投資スタイル

    var displayCountry: String { baseCountry.isEmpty ? "-" : baseCountry }
}

// MARK: - Holding Valuation (時価評価済みの保有明細)
struct HoldingValuation: Identifiable {
    let holding: ActivistHolding
    let fund: ActivistFund
    let currentPrice: Double
    let isLivePrice: Bool       // 現在株価をAPIから取得できたか

    var id: String { holding.id }

    /// 取得原価（百万円）
    var costBasis: Double { holding.costBasis }

    /// 現在評価額（百万円）
    var marketValue: Double { holding.shares * currentPrice / 1_000_000 }

    /// 含み損益（百万円）
    var unrealizedPL: Double { marketValue - costBasis }

    /// 含み損益率（%）
    var unrealizedPLPercent: Double {
        guard costBasis > 0 else { return 0 }
        return unrealizedPL / costBasis * 100
    }

    var isGain: Bool { unrealizedPL >= 0 }

    var plColor: Color { isGain ? Color.dcfPositive : Color.dcfNegative }

    var plSignedText: String { unrealizedPL.toSignedMillionsString() }

    var plPercentText: String { unrealizedPLPercent.toSignedPercentString() }
}

// MARK: - Fund Aggregate (ファンド別集計)
struct FundAggregate: Identifiable {
    let fund: ActivistFund
    let valuations: [HoldingValuation]

    var id: String { fund.id }

    /// 投資額合計（取得原価, 百万円）
    var totalCost: Double { valuations.reduce(0) { $0 + $1.costBasis } }

    /// 現在評価額合計（百万円）
    var totalMarketValue: Double { valuations.reduce(0) { $0 + $1.marketValue } }

    /// 含み損益合計（百万円）
    var totalUnrealizedPL: Double { totalMarketValue - totalCost }

    /// 含み損益率（%）
    var unrealizedPLPercent: Double {
        guard totalCost > 0 else { return 0 }
        return totalUnrealizedPL / totalCost * 100
    }

    /// 含み益のみ合計（百万円）
    var totalGain: Double { valuations.filter { $0.isGain }.reduce(0) { $0 + $1.unrealizedPL } }

    /// 含み損のみ合計（百万円, 負値）
    var totalLoss: Double { valuations.filter { !$0.isGain }.reduce(0) { $0 + $1.unrealizedPL } }

    var gainCount: Int { valuations.filter { $0.isGain }.count }
    var lossCount: Int { valuations.filter { !$0.isGain }.count }
    var holdingCount: Int { valuations.count }

    var isGain: Bool { totalUnrealizedPL >= 0 }

    var bestHolding: HoldingValuation? {
        valuations.max { $0.unrealizedPL < $1.unrealizedPL }
    }

    var worstHolding: HoldingValuation? {
        valuations.min { $0.unrealizedPL < $1.unrealizedPL }
    }

    /// 評価額が大きい順の保有明細
    var sortedValuations: [HoldingValuation] {
        valuations.sorted { $0.marketValue > $1.marketValue }
    }
}

// MARK: - Sector Aggregate (業種別集計)
struct SectorAggregate: Identifiable {
    let sector: String
    let valuations: [HoldingValuation]

    var id: String { sector }

    var totalCost: Double { valuations.reduce(0) { $0 + $1.costBasis } }
    var totalMarketValue: Double { valuations.reduce(0) { $0 + $1.marketValue } }
    var totalUnrealizedPL: Double { totalMarketValue - totalCost }
    var unrealizedPLPercent: Double {
        guard totalCost > 0 else { return 0 }
        return totalUnrealizedPL / totalCost * 100
    }
    var holdingCount: Int { valuations.count }
    var fundCount: Int { Set(valuations.map { $0.fund.id }).count }
    var isGain: Bool { totalUnrealizedPL >= 0 }
}

// MARK: - Stock Aggregate (銘柄別集計: 複数ファンドが同一銘柄を保有するケース)
struct StockAggregate: Identifiable {
    let code: String
    let name: String
    let sector: String
    let valuations: [HoldingValuation]

    var id: String { code }

    var currentPrice: Double { valuations.first?.currentPrice ?? 0 }
    var totalShares: Double { valuations.reduce(0) { $0 + $1.holding.shares } }
    var totalOwnershipRatio: Double { valuations.reduce(0) { $0 + $1.holding.ownershipRatio } }
    var totalCost: Double { valuations.reduce(0) { $0 + $1.costBasis } }
    var totalMarketValue: Double { valuations.reduce(0) { $0 + $1.marketValue } }
    var totalUnrealizedPL: Double { totalMarketValue - totalCost }
    var unrealizedPLPercent: Double {
        guard totalCost > 0 else { return 0 }
        return totalUnrealizedPL / totalCost * 100
    }
    var isGain: Bool { totalUnrealizedPL >= 0 }
    var fundNames: [String] { valuations.map { $0.fund.name } }

    /// 加重平均取得単価（円）
    var weightedAverageCost: Double {
        guard totalShares > 0 else { return 0 }
        return valuations.reduce(0) { $0 + $1.holding.shares * $1.holding.averageCost } / totalShares
    }
}

// MARK: - カテゴリ別集計
struct CategoryBreakdown: Identifiable {
    let category: ActivistCategory
    let cost: Double            // 投資額（百万円）
    let marketValue: Double     // 現在評価額（百万円）

    var id: String { category.rawValue }
    var pl: Double { marketValue - cost }
    var plPercent: Double {
        guard cost > 0 else { return 0 }
        return pl / cost * 100
    }
    var isGain: Bool { pl >= 0 }
}

// MARK: - 全体集計サマリー
struct ActivistAggregate {
    let funds: [FundAggregate]
    let stocks: [StockAggregate]
    let sectors: [SectorAggregate]
    let dataAsOf: String        // 保有データの基準日（報告書ベース）
    let pricedAt: Date          // 株価取得時刻
    let livePriceCount: Int     // 現在株価をAPIから取得できた銘柄数
    let priceRequestCount: Int  // 株価を取得しようとした銘柄数

    static let empty = ActivistAggregate(
        funds: [], stocks: [], sectors: [],
        dataAsOf: "-", pricedAt: Date(), livePriceCount: 0, priceRequestCount: 0
    )

    var allValuations: [HoldingValuation] { funds.flatMap { $0.valuations } }

    /// 日本株への投資額合計（取得原価, 百万円）
    var totalCost: Double { funds.reduce(0) { $0 + $1.totalCost } }

    /// 現在評価額合計（百万円）
    var totalMarketValue: Double { funds.reduce(0) { $0 + $1.totalMarketValue } }

    /// 含み損益合計（百万円）
    var totalUnrealizedPL: Double { totalMarketValue - totalCost }

    /// 含み損益率（%）
    var unrealizedPLPercent: Double {
        guard totalCost > 0 else { return 0 }
        return totalUnrealizedPL / totalCost * 100
    }

    /// 含み益の合計（百万円）
    var totalGain: Double { allValuations.filter { $0.isGain }.reduce(0) { $0 + $1.unrealizedPL } }

    /// 含み損の合計（百万円, 負値）
    var totalLoss: Double { allValuations.filter { !$0.isGain }.reduce(0) { $0 + $1.unrealizedPL } }

    var fundCount: Int { funds.count }
    var holdingCount: Int { allValuations.count }
    var stockCount: Int { stocks.count }
    var gainCount: Int { allValuations.filter { $0.isGain }.count }
    var lossCount: Int { allValuations.filter { !$0.isGain }.count }
    var isGain: Bool { totalUnrealizedPL >= 0 }

    /// 含み益上位（銘柄別）
    func topGainers(_ limit: Int = 5) -> [StockAggregate] {
        stocks.filter { $0.totalUnrealizedPL > 0 }
            .sorted { $0.totalUnrealizedPL > $1.totalUnrealizedPL }
            .prefix(limit).map { $0 }
    }

    /// 含み損上位（銘柄別）
    func topLosers(_ limit: Int = 5) -> [StockAggregate] {
        stocks.filter { $0.totalUnrealizedPL < 0 }
            .sorted { $0.totalUnrealizedPL < $1.totalUnrealizedPL }
            .prefix(limit).map { $0 }
    }

    /// カテゴリ別（海外／国内／エンゲージ）の投資額・含み損益
    var categoryBreakdown: [CategoryBreakdown] {
        ActivistCategory.allCases.compactMap { category in
            let target = funds.filter { $0.fund.category == category }
            guard !target.isEmpty else { return nil }
            let cost = target.reduce(0) { $0 + $1.totalCost }
            let mv = target.reduce(0) { $0 + $1.totalMarketValue }
            return CategoryBreakdown(category: category, cost: cost, marketValue: mv)
        }
    }

    var priceSourceLabel: String {
        if priceRequestCount == 0 { return "株価未取得" }
        if livePriceCount == priceRequestCount { return "全銘柄リアルタイム株価" }
        if livePriceCount == 0 { return "参考株価（API取得失敗）" }
        return "リアルタイム \(livePriceCount)/\(priceRequestCount) 銘柄"
    }
}

// MARK: - 集計ソート条件
enum ActivistSortOrder: String, CaseIterable, Identifiable {
    case marketValue = "評価額順"
    case unrealizedPL = "含み損益順"
    case plPercent = "損益率順"
    case cost = "投資額順"

    var id: String { rawValue }
}

// MARK: - 集計表示軸
enum ActivistBreakdownAxis: String, CaseIterable, Identifiable {
    case fund = "ファンド別"
    case stock = "銘柄別"
    case sector = "業種別"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .fund:   return "person.2.badge.gearshape"
        case .stock:  return "building.2"
        case .sector: return "square.grid.2x2"
        }
    }
}
