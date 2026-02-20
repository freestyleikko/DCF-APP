import Foundation
import SwiftUI

// MARK: - Scenario Type
enum ScenarioType: String, CaseIterable, Identifiable {
    case optimistic = "楽観"
    case base = "普通"
    case pessimistic = "悲観"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .optimistic:  return .green
        case .base:        return .blue
        case .pessimistic: return Color(red: 0.9, green: 0.2, blue: 0.2)
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .optimistic:  return [Color(red: 0.1, green: 0.7, blue: 0.4), Color(red: 0.0, green: 0.5, blue: 0.3)]
        case .base:        return [Color(red: 0.2, green: 0.5, blue: 0.9), Color(red: 0.1, green: 0.3, blue: 0.7)]
        case .pessimistic: return [Color(red: 0.9, green: 0.3, blue: 0.3), Color(red: 0.7, green: 0.1, blue: 0.1)]
        }
    }

    var icon: String {
        switch self {
        case .optimistic:  return "arrow.up.circle.fill"
        case .base:        return "equal.circle.fill"
        case .pessimistic: return "arrow.down.circle.fill"
        }
    }

    var description: String {
        switch self {
        case .optimistic:  return "高成長・業界追い風"
        case .base:        return "過去実績ベース"
        case .pessimistic: return "低成長・逆風環境"
        }
    }
}

// MARK: - DCF Assumptions
struct DCFAssumptions {
    var revenueGrowthRates: [Double]     // 予測期間の売上成長率 (%)
    var operatingMargin: Double           // 営業利益率 (%)
    var taxRate: Double                   // 実効税率 (%)
    var capexToRevenue: Double            // CapEx/売上比率 (%)
    var workingCapitalChangeRate: Double  // 運転資本変化率 (売上比%)
    var depreciationRate: Double          // 減価償却/売上比率 (%)
    var wacc: Double                      // 加重平均資本コスト (%)
    var terminalGrowthRate: Double        // ターミナル成長率 (%)
    var projectionYears: Int             // 予測期間 (年)
    var riskFreeRate: Double             // 無リスク金利 (%)
    var equityRiskPremium: Double        // エクイティリスクプレミアム (%)
    var costOfDebt: Double               // 負債コスト (%)

    static func baseAssumptions(from stock: StockModel, industryAdj: IndustryAdjustment) -> DCFAssumptions {
        let avgGrowth = stock.financial.averageRevenueGrowth
        let adjGrowth = avgGrowth + industryAdj.growthAdjustment
        let growthRates = (0..<10).map { year in
            max(adjGrowth - Double(year) * 0.5, industryAdj.terminalGrowthRate + 0.5)
        }
        return DCFAssumptions(
            revenueGrowthRates: growthRates,
            operatingMargin: stock.financial.averageOperatingMargin,
            taxRate: 30.0,
            capexToRevenue: 5.0,
            workingCapitalChangeRate: 1.0,
            depreciationRate: 4.0,
            wacc: calculateWACC(stock: stock, industryAdj: industryAdj),
            terminalGrowthRate: industryAdj.terminalGrowthRate,
            projectionYears: 10,
            riskFreeRate: 1.0,
            equityRiskPremium: 5.5,
            costOfDebt: 2.0
        )
    }

    private static func calculateWACC(stock: StockModel, industryAdj: IndustryAdjustment) -> Double {
        let rf = 1.0   // 無リスク金利 (日本10年国債)
        let erp = 5.5  // エクイティリスクプレミアム
        let beta = max(stock.info.beta, 0.3)
        let ke = rf + beta * erp  // CAPM

        let totalCapital = stock.info.marketCap + stock.financial.totalDebt
        guard totalCapital > 0 else { return ke }
        let eRatio = stock.info.marketCap / totalCapital
        let dRatio = stock.financial.totalDebt / totalCapital
        let kd = 2.0
        let taxRate = 0.30

        return eRatio * ke + dRatio * kd * (1 - taxRate)
    }
}

// MARK: - DCF Result
struct DCFResult: Identifiable {
    let id = UUID()
    var scenario: ScenarioType
    var assumptions: DCFAssumptions
    var projectedRevenue: [Double]       // 予測売上高
    var projectedFCF: [Double]           // 予測FCF
    var discountedFCF: [Double]          // 割引後FCF
    var terminalValue: Double            // ターミナルバリュー
    var pvTerminalValue: Double          // ターミナルバリューの現在価値
    var enterpriseValue: Double          // 企業価値
    var equityValue: Double              // 株主価値
    var intrinsicValuePerShare: Double   // 1株あたり理論株価
    var currentPrice: Double             // 現在株価
    var upside: Double                   // 乖離率 (%)

    var isUndervalued: Bool { upside > 0 }

    var upsideText: String {
        let sign = upside >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", upside))%"
    }

    var valuationLabel: String {
        if upside > 30 { return "割安" }
        if upside > 10 { return "やや割安" }
        if upside > -10 { return "適正" }
        if upside > -30 { return "やや割高" }
        return "割高"
    }

    var valuationColor: Color {
        if upside > 10 { return .green }
        if upside > -10 { return .blue }
        return Color(red: 0.9, green: 0.2, blue: 0.2)
    }
}

// MARK: - Industry Adjustment
struct IndustryAdjustment {
    var sectorName: String
    var growthAdjustment: Double      // 成長率調整値 (%)
    var waccAdjustment: Double        // WACC調整値 (%)
    var terminalGrowthRate: Double    // ターミナル成長率 (%)
    var industryOutlook: String       // 業界見通し
    var keyRisks: [String]            // 主なリスク
    var keyOpportunities: [String]    // 主な機会
}

// MARK: - App State
enum AppState {
    case home
    case loading(String)
    case result(StockModel, [DCFResult])
    case error(String)
}
