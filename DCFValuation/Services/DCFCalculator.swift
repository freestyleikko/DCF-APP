import Foundation

// MARK: - DCF Calculator Engine
struct DCFCalculator {

    // MARK: - Main Calculation
    static func calculate(stock: StockModel, industryAdj: IndustryAdjustment) -> [DCFResult] {
        return ScenarioType.allCases.map { scenario in
            calculateScenario(stock: stock, scenario: scenario, industryAdj: industryAdj)
        }
    }

    // MARK: - Per-Scenario Calculation
    static func calculateScenario(
        stock: StockModel,
        scenario: ScenarioType,
        industryAdj: IndustryAdjustment
    ) -> DCFResult {

        let assumptions = buildAssumptions(stock: stock, scenario: scenario, industryAdj: industryAdj)
        let baseRevenue = stock.financial.revenue.first ?? 100_000

        // --- Step 1: Project Revenue and FCF ---
        var projectedRevenue: [Double] = []
        var projectedFCF: [Double] = []
        var currentRevenue = baseRevenue

        for year in 0..<assumptions.projectionYears {
            let growthRate = year < assumptions.revenueGrowthRates.count
                ? assumptions.revenueGrowthRates[year]
                : assumptions.revenueGrowthRates.last ?? 2.0

            currentRevenue *= (1 + growthRate / 100)
            projectedRevenue.append(currentRevenue)

            // FCF = EBIT × (1 - t) + D&A - CapEx - ΔWC
            let ebit = currentRevenue * (assumptions.operatingMargin / 100)
            let nopat = ebit * (1 - assumptions.taxRate / 100)         // 税引後営業利益
            let depreciation = currentRevenue * (assumptions.depreciationRate / 100)
            let capex = currentRevenue * (assumptions.capexToRevenue / 100)
            let deltaWC = currentRevenue * (assumptions.workingCapitalChangeRate / 100)
            let fcf = nopat + depreciation - capex - deltaWC

            projectedFCF.append(fcf)
        }

        // --- Step 2: Discount FCF to Present Value ---
        let wacc = assumptions.wacc / 100
        let discountedFCF = projectedFCF.enumerated().map { (year, fcf) in
            fcf / pow(1 + wacc, Double(year + 1))
        }

        // --- Step 3: Terminal Value (Gordon Growth Model) ---
        let lastFCF = projectedFCF.last ?? 0
        let terminalGrowth = assumptions.terminalGrowthRate / 100
        guard wacc > terminalGrowth else {
            // WACCとターミナル成長率が逆転した場合のフォールバック
            return buildEmptyResult(scenario: scenario, assumptions: assumptions, currentPrice: stock.info.currentPrice)
        }

        let terminalValue = lastFCF * (1 + terminalGrowth) / (wacc - terminalGrowth)
        let pvTerminalValue = terminalValue / pow(1 + wacc, Double(assumptions.projectionYears))

        // --- Step 4: Enterprise Value ---
        let sumDiscountedFCF = discountedFCF.reduce(0, +)
        let enterpriseValue = sumDiscountedFCF + pvTerminalValue

        // --- Step 5: Equity Value ---
        let netDebt = stock.financial.netDebt
        let equityValue = enterpriseValue - netDebt

        // --- Step 6: Intrinsic Value per Share ---
        let shares = stock.info.sharesOutstanding
        let intrinsicValue: Double
        if shares > 0 {
            // Yahoo FinanceのsharesOutstandingは株数単位（百万円に変換不要）
            // 企業価値は百万円単位 → 1株あたりの価値を計算
            intrinsicValue = (equityValue * 1_000_000) / shares
        } else {
            // sharesOutstandingが取れない場合は時価総額から逆算
            let currentMarketCap = stock.info.marketCap
            let impliedShares = currentMarketCap > 0 ? currentMarketCap * 1_000_000 / stock.info.currentPrice : 0
            intrinsicValue = impliedShares > 0 ? (equityValue * 1_000_000) / impliedShares : equityValue / currentMarketCap * stock.info.currentPrice
        }

        let currentPrice = stock.info.currentPrice
        let upside = currentPrice > 0 ? ((intrinsicValue - currentPrice) / currentPrice) * 100 : 0

        return DCFResult(
            scenario: scenario,
            assumptions: assumptions,
            projectedRevenue: projectedRevenue,
            projectedFCF: projectedFCF,
            discountedFCF: discountedFCF,
            terminalValue: terminalValue,
            pvTerminalValue: pvTerminalValue,
            enterpriseValue: enterpriseValue,
            equityValue: equityValue,
            intrinsicValuePerShare: intrinsicValue,
            currentPrice: currentPrice,
            upside: upside
        )
    }

    // MARK: - Build Scenario Assumptions
    private static func buildAssumptions(
        stock: StockModel,
        scenario: ScenarioType,
        industryAdj: IndustryAdjustment
    ) -> DCFAssumptions {

        let rf = 1.0     // 無リスク金利 (日本10年国債)
        let erp = 5.5    // エクイティリスクプレミアム
        let beta = max(stock.info.beta, 0.3)
        let ke = rf + beta * erp

        let totalCapital = stock.info.marketCap + stock.financial.totalDebt
        let eRatio = totalCapital > 0 ? stock.info.marketCap / totalCapital : 0.7
        let dRatio = 1 - eRatio
        let kd = 2.0
        let taxRate = 30.0
        let baseWACC = eRatio * ke + dRatio * kd * (1 - taxRate / 100)

        let avgGrowth = stock.financial.averageRevenueGrowth
        let baseGrowth = avgGrowth + industryAdj.growthAdjustment
        let baseMargin = stock.financial.averageOperatingMargin
        let baseTermGrowth = industryAdj.terminalGrowthRate

        switch scenario {
        case .optimistic:
            // 楽観: 高成長、低WACC、高ターミナル成長
            let optGrowthRates = (0..<10).map { year -> Double in
                let rate = baseGrowth * 1.3 - Double(year) * 0.5
                return max(rate, baseTermGrowth + 1.0)
            }
            return DCFAssumptions(
                revenueGrowthRates: optGrowthRates,
                operatingMargin: min(baseMargin * 1.15, 35.0),
                taxRate: 30.0,
                capexToRevenue: 4.5,
                workingCapitalChangeRate: 0.8,
                depreciationRate: 4.0,
                wacc: max(baseWACC - 1.0, 3.0),
                terminalGrowthRate: min(baseTermGrowth + 0.5, 3.5),
                projectionYears: 10,
                riskFreeRate: rf,
                equityRiskPremium: erp,
                costOfDebt: kd
            )

        case .base:
            // 普通: 過去実績ベース
            let baseGrowthRates = (0..<10).map { year -> Double in
                let rate = baseGrowth - Double(year) * 0.3
                return max(rate, baseTermGrowth + 0.5)
            }
            return DCFAssumptions(
                revenueGrowthRates: baseGrowthRates,
                operatingMargin: baseMargin,
                taxRate: 30.0,
                capexToRevenue: 5.0,
                workingCapitalChangeRate: 1.0,
                depreciationRate: 4.0,
                wacc: baseWACC,
                terminalGrowthRate: baseTermGrowth,
                projectionYears: 10,
                riskFreeRate: rf,
                equityRiskPremium: erp,
                costOfDebt: kd
            )

        case .pessimistic:
            // 悲観: 低成長、高WACC、低ターミナル成長
            let pesGrowthRates = (0..<10).map { year -> Double in
                let rate = baseGrowth * 0.7 - Double(year) * 0.3
                return max(rate, max(baseTermGrowth - 0.5, 0.5))
            }
            return DCFAssumptions(
                revenueGrowthRates: pesGrowthRates,
                operatingMargin: max(baseMargin * 0.85, 1.0),
                taxRate: 30.0,
                capexToRevenue: 5.5,
                workingCapitalChangeRate: 1.2,
                depreciationRate: 4.0,
                wacc: baseWACC + 1.5,
                terminalGrowthRate: max(baseTermGrowth - 0.5, 0.5),
                projectionYears: 10,
                riskFreeRate: rf,
                equityRiskPremium: erp,
                costOfDebt: kd
            )
        }
    }

    private static func buildEmptyResult(
        scenario: ScenarioType,
        assumptions: DCFAssumptions,
        currentPrice: Double
    ) -> DCFResult {
        return DCFResult(
            scenario: scenario,
            assumptions: assumptions,
            projectedRevenue: [],
            projectedFCF: [],
            discountedFCF: [],
            terminalValue: 0,
            pvTerminalValue: 0,
            enterpriseValue: 0,
            equityValue: 0,
            intrinsicValuePerShare: 0,
            currentPrice: currentPrice,
            upside: -100
        )
    }
}
