import Foundation

// MARK: - Stock Info
struct StockInfo: Identifiable, Codable {
    let id: UUID
    var code: String            // 証券コード (e.g., "7203")
    var name: String            // 銘柄名 (e.g., "トヨタ自動車")
    var exchange: String        // 市場 (e.g., "東証プライム")
    var sector: String          // 業種 (e.g., "輸送用機器")
    var sectorCode: String      // 業種コード
    var currentPrice: Double    // 現在株価 (円)
    var previousClose: Double   // 前日終値
    var priceChange: Double     // 前日比
    var priceChangePercent: Double // 前日比(%)
    var marketCap: Double       // 時価総額 (百万円)
    var sharesOutstanding: Double  // 発行済株式数
    var beta: Double            // ベータ値
    var dividendYield: Double   // 配当利回り(%)
    var per: Double             // PER
    var pbr: Double             // PBR
    var eps: Double             // EPS
    var bps: Double             // BPS
    var roe: Double             // ROE(%)
    var currency: String        // 通貨

    init(code: String) {
        self.id = UUID()
        self.code = code
        self.name = ""
        self.exchange = "東証プライム"
        self.sector = ""
        self.sectorCode = ""
        self.currentPrice = 0
        self.previousClose = 0
        self.priceChange = 0
        self.priceChangePercent = 0
        self.marketCap = 0
        self.sharesOutstanding = 0
        self.beta = 1.0
        self.dividendYield = 0
        self.per = 0
        self.pbr = 0
        self.eps = 0
        self.bps = 0
        self.roe = 0
        self.currency = "JPY"
    }
}

// MARK: - Financial Data
struct FinancialData: Codable {
    var revenue: [Double]           // 売上高 (百万円, 過去5年 新→旧)
    var operatingIncome: [Double]   // 営業利益 (百万円)
    var netIncome: [Double]         // 純利益 (百万円)
    var freeCashFlow: [Double]      // フリーキャッシュフロー (百万円)
    var operatingCashFlow: [Double] // 営業キャッシュフロー (百万円)
    var capex: [Double]             // 設備投資 (百万円)
    var ebitda: [Double]            // EBITDA (百万円)
    var totalDebt: Double           // 有利子負債 (百万円)
    var cash: Double                // 現金・現金同等物 (百万円)
    var totalAssets: Double         // 総資産 (百万円)
    var equity: Double              // 純資産 (百万円)
    var years: [Int]                // 対応年度

    // 計算済み指標
    var revenueGrowthRate: Double { // 直近売上成長率(%)
        guard revenue.count >= 2, revenue[1] > 0 else { return 0 }
        return (revenue[0] / revenue[1] - 1) * 100
    }

    var averageRevenueGrowth: Double { // 平均売上成長率(%)
        guard revenue.count >= 2 else { return 0 }
        var growthRates: [Double] = []
        for i in 0..<(revenue.count - 1) {
            if revenue[i + 1] > 0 {
                growthRates.append((revenue[i] / revenue[i + 1] - 1) * 100)
            }
        }
        return growthRates.isEmpty ? 0 : growthRates.reduce(0, +) / Double(growthRates.count)
    }

    var latestOperatingMargin: Double { // 直近営業利益率(%)
        guard !revenue.isEmpty, !operatingIncome.isEmpty, revenue[0] > 0 else { return 0 }
        return (operatingIncome[0] / revenue[0]) * 100
    }

    var averageOperatingMargin: Double { // 平均営業利益率(%)
        guard !revenue.isEmpty, !operatingIncome.isEmpty else { return 0 }
        let count = min(revenue.count, operatingIncome.count)
        var margins: [Double] = []
        for i in 0..<count {
            if revenue[i] > 0 { margins.append(operatingIncome[i] / revenue[i] * 100) }
        }
        return margins.isEmpty ? 0 : margins.reduce(0, +) / Double(margins.count)
    }

    var latestFCFMargin: Double { // FCFマージン(%)
        guard !revenue.isEmpty, !freeCashFlow.isEmpty, revenue[0] > 0 else { return 0 }
        return (freeCashFlow[0] / revenue[0]) * 100
    }

    var netDebt: Double { // 純有利子負債
        return totalDebt - cash
    }

    init() {
        revenue = []
        operatingIncome = []
        netIncome = []
        freeCashFlow = []
        operatingCashFlow = []
        capex = []
        ebitda = []
        totalDebt = 0
        cash = 0
        totalAssets = 0
        equity = 0
        years = []
    }
}

// MARK: - Full Stock Model
struct StockModel: Identifiable {
    let id: UUID
    var info: StockInfo
    var financial: FinancialData

    init(code: String) {
        self.id = UUID()
        self.info = StockInfo(code: code)
        self.financial = FinancialData()
    }
}
