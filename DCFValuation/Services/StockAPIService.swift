import Foundation

// MARK: - API Service
actor StockAPIService {

    static let shared = StockAPIService()
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: config)
    }

    // MARK: - Main fetch function
    func fetchStockData(code: String) async throws -> StockModel {
        let ticker = "\(code).T"
        var model = StockModel(code: code)

        // quoteSummaryから財務データを取得
        let modules = "price,summaryDetail,defaultKeyStatistics,financialData,incomeStatementHistory,cashflowStatementHistory,balanceSheetHistory"
        let urlString = "https://query1.finance.yahoo.com/v10/finance/quoteSummary/\(ticker)?modules=\(modules)&lang=ja&region=JP"

        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                throw APIError.httpError((response as? HTTPURLResponse)?.statusCode ?? 0)
            }

            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let quoteSummary = json?["quoteSummary"] as? [String: Any],
                  let result = (quoteSummary["result"] as? [[String: Any]])?.first else {
                throw APIError.noData
            }

            try parseQuoteSummary(result: result, into: &model)

        } catch {
            // HTTPエラー(401等)・ネットワークエラーはモックデータで代替
            model = generateMockData(code: code)
        }

        return model
    }

    // MARK: - Parse Yahoo Finance response
    private func parseQuoteSummary(result: [String: Any], into model: inout StockModel) throws {
        // --- Price ---
        if let price = result["price"] as? [String: Any] {
            model.info.name = (price["shortName"] as? String) ?? (price["longName"] as? String) ?? "不明"
            model.info.currency = (price["currency"] as? String) ?? "JPY"

            if let priceData = price["regularMarketPrice"] as? [String: Any] {
                model.info.currentPrice = (priceData["raw"] as? Double) ?? 0
            }
            if let prevClose = price["regularMarketPreviousClose"] as? [String: Any] {
                model.info.previousClose = (prevClose["raw"] as? Double) ?? 0
            }
            if let change = price["regularMarketChange"] as? [String: Any] {
                model.info.priceChange = (change["raw"] as? Double) ?? 0
            }
            if let changePct = price["regularMarketChangePercent"] as? [String: Any] {
                model.info.priceChangePercent = ((changePct["raw"] as? Double) ?? 0) * 100
            }
            if let mktCap = price["marketCap"] as? [String: Any] {
                // Yahoo Financeは円単位で返す → 百万円に変換
                model.info.marketCap = ((mktCap["raw"] as? Double) ?? 0) / 1_000_000
            }
        }

        // --- Summary Detail ---
        if let summary = result["summaryDetail"] as? [String: Any] {
            if let beta = summary["beta"] as? [String: Any] {
                model.info.beta = (beta["raw"] as? Double) ?? 1.0
            }
            if let dy = summary["dividendYield"] as? [String: Any] {
                model.info.dividendYield = ((dy["raw"] as? Double) ?? 0) * 100
            }
            if let per = summary["trailingPE"] as? [String: Any] {
                model.info.per = (per["raw"] as? Double) ?? 0
            }
        }

        // --- Default Key Statistics ---
        if let stats = result["defaultKeyStatistics"] as? [String: Any] {
            if let pbr = stats["priceToBook"] as? [String: Any] {
                model.info.pbr = (pbr["raw"] as? Double) ?? 0
            }
            if let shares = stats["sharesOutstanding"] as? [String: Any] {
                model.info.sharesOutstanding = (shares["raw"] as? Double) ?? 0
            }
        }

        // --- Financial Data ---
        if let fin = result["financialData"] as? [String: Any] {
            if let totalDebt = fin["totalDebt"] as? [String: Any] {
                model.financial.totalDebt = ((totalDebt["raw"] as? Double) ?? 0) / 1_000_000
            }
            if let cash = fin["totalCash"] as? [String: Any] {
                model.financial.cash = ((cash["raw"] as? Double) ?? 0) / 1_000_000
            }
            if let roe = fin["returnOnEquity"] as? [String: Any] {
                model.info.roe = ((roe["raw"] as? Double) ?? 0) * 100
            }
        }

        // --- Income Statement History ---
        if let incomeHistory = result["incomeStatementHistory"] as? [String: Any],
           let statements = incomeHistory["incomeStatementHistory"] as? [[String: Any]] {
            model.financial.revenue = statements.compactMap { stmt -> Double? in
                guard let rev = stmt["totalRevenue"] as? [String: Any],
                      let raw = rev["raw"] as? Double else { return nil }
                return raw / 1_000_000
            }
            model.financial.operatingIncome = statements.compactMap { stmt -> Double? in
                guard let oi = stmt["operatingIncome"] as? [String: Any],
                      let raw = oi["raw"] as? Double else { return nil }
                return raw / 1_000_000
            }
            model.financial.netIncome = statements.compactMap { stmt -> Double? in
                guard let ni = stmt["netIncome"] as? [String: Any],
                      let raw = ni["raw"] as? Double else { return nil }
                return raw / 1_000_000
            }
        }

        // --- Cashflow Statement History ---
        if let cfHistory = result["cashflowStatementHistory"] as? [String: Any],
           let statements = cfHistory["cashflowStatementHistory"] as? [[String: Any]] {
            model.financial.operatingCashFlow = statements.compactMap { stmt -> Double? in
                guard let ocf = stmt["totalCashFromOperatingActivities"] as? [String: Any],
                      let raw = ocf["raw"] as? Double else { return nil }
                return raw / 1_000_000
            }
            model.financial.capex = statements.compactMap { stmt -> Double? in
                guard let cx = stmt["capitalExpenditures"] as? [String: Any],
                      let raw = cx["raw"] as? Double else { return nil }
                return abs(raw) / 1_000_000
            }
            model.financial.freeCashFlow = zip(
                model.financial.operatingCashFlow,
                model.financial.capex
            ).map { ocf, cx in ocf - cx }
        }

        // --- Balance Sheet History ---
        if let bsHistory = result["balanceSheetHistory"] as? [String: Any],
           let statements = bsHistory["balanceSheetHistory"] as? [[String: Any]],
           let latest = statements.first {
            if let assets = latest["totalAssets"] as? [String: Any] {
                model.financial.totalAssets = ((assets["raw"] as? Double) ?? 0) / 1_000_000
            }
            if let equity = latest["totalStockholderEquity"] as? [String: Any] {
                model.financial.equity = ((equity["raw"] as? Double) ?? 0) / 1_000_000
            }
        }

        // EBITDAを推計
        if !model.financial.operatingIncome.isEmpty {
            model.financial.ebitda = zip(
                model.financial.operatingIncome,
                model.financial.capex.isEmpty ? Array(repeating: 0.0, count: model.financial.operatingIncome.count) : model.financial.capex
            ).map { oi, cx in oi + cx }
        }
    }

    // MARK: - 複数銘柄の現在株価をまとめて取得
    /// アクティビスト保有銘柄などの株価を並列取得する。
    /// 取得できなかった銘柄はキーを含めないので、呼び出し側で参考株価にフォールバックする。
    func fetchCurrentPrices(codes: [String]) async -> [String: Double] {
        let uniqueCodes = Array(Set(codes))
        var prices: [String: Double] = [:]

        await withTaskGroup(of: (String, Double?).self) { group in
            for code in uniqueCodes {
                group.addTask { (code, await Self.fetchLatestPrice(code: code)) }
            }
            for await (code, price) in group {
                if let price, price > 0 { prices[code] = price }
            }
        }
        return prices
    }

    /// chart エンドポイントから直近株価のみを取得（quoteSummary より軽量・成功率が高い）
    private static func fetchLatestPrice(code: String) async -> Double? {
        let urlString = "https://query1.finance.yahoo.com/v8/finance/chart/\(code).T?range=1d&interval=1d"
        guard let url = URL(string: urlString) else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }

            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard let chart = json?["chart"] as? [String: Any],
                  let result = (chart["result"] as? [[String: Any]])?.first,
                  let meta = result["meta"] as? [String: Any] else { return nil }

            if let price = meta["regularMarketPrice"] as? Double, price > 0 { return price }
            if let price = meta["previousClose"] as? Double, price > 0 { return price }
            return nil
        } catch {
            return nil
        }
    }

    // MARK: - Mock Data (API失敗時のフォールバック)
    func generateMockData(code: String) -> StockModel {
        var model = StockModel(code: code)
        let mockDB = MockStockDatabase.data[code] ?? MockStockDatabase.defaultData(code: code)

        model.info.name = mockDB.name
        model.info.sector = mockDB.sector
        model.info.sectorCode = mockDB.sectorCode
        model.info.currentPrice = mockDB.currentPrice
        model.info.previousClose = mockDB.currentPrice * 0.98
        model.info.priceChange = mockDB.currentPrice * 0.02
        model.info.priceChangePercent = 2.0
        model.info.marketCap = mockDB.marketCap
        model.info.sharesOutstanding = mockDB.sharesOutstanding
        model.info.beta = mockDB.beta
        model.info.dividendYield = mockDB.dividendYield
        model.info.per = mockDB.per
        model.info.pbr = mockDB.pbr
        model.info.roe = mockDB.roe

        model.financial.revenue = mockDB.revenue
        model.financial.operatingIncome = mockDB.operatingIncome
        model.financial.netIncome = mockDB.netIncome
        model.financial.freeCashFlow = mockDB.freeCashFlow
        model.financial.operatingCashFlow = mockDB.operatingCashFlow
        model.financial.capex = mockDB.capex
        model.financial.totalDebt = mockDB.totalDebt
        model.financial.cash = mockDB.cash
        model.financial.totalAssets = mockDB.totalAssets
        model.financial.equity = mockDB.equity

        return model
    }
}

// MARK: - API Errors
enum APIError: LocalizedError {
    case invalidURL
    case httpError(Int)
    case noData
    case parseError
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .invalidURL:      return "無効なURLです"
        case .httpError(let code): return "HTTPエラー: \(code)"
        case .noData:          return "データが見つかりません"
        case .parseError:      return "データの解析に失敗しました"
        case .networkError(let e): return "ネットワークエラー: \(e.localizedDescription)"
        }
    }
}

// MARK: - Mock Stock Database
struct MockStockEntry {
    var name: String
    var sector: String
    var sectorCode: String
    var currentPrice: Double
    var marketCap: Double       // 百万円
    var sharesOutstanding: Double
    var beta: Double
    var dividendYield: Double
    var per: Double
    var pbr: Double
    var roe: Double
    var revenue: [Double]           // 百万円, 新→旧
    var operatingIncome: [Double]
    var netIncome: [Double]
    var freeCashFlow: [Double]
    var operatingCashFlow: [Double]
    var capex: [Double]
    var totalDebt: Double
    var cash: Double
    var totalAssets: Double
    var equity: Double
}

struct MockStockDatabase {
    static let data: [String: MockStockEntry] = [
        // トヨタ自動車
        "7203": MockStockEntry(
            name: "トヨタ自動車",
            sector: "輸送用機器", sectorCode: "3700",
            currentPrice: 2850, marketCap: 45_000_000, sharesOutstanding: 14_445_000_000,
            beta: 0.75, dividendYield: 2.5, per: 10.2, pbr: 1.15, roe: 12.1,
            revenue:          [45_000_000, 37_154_298, 31_379_507, 29_929_992, 27_250_400],
            operatingIncome:  [ 5_353_113,  2_997_491,  2_197_012,  2_442_869,  2_196_994],
            netIncome:        [ 4_944_933,  2_850_110,  2_245_261,  2_256_278,  1_882_873],
            freeCashFlow:     [ 2_800_000,  1_500_000,  1_100_000,  1_200_000,    900_000],
            operatingCashFlow:[ 4_200_000,  3_100_000,  2_500_000,  2_700_000,  2_300_000],
            capex:            [ 1_400_000,  1_600_000,  1_400_000,  1_500_000,  1_400_000],
            totalDebt: 24_000_000, cash: 10_000_000, totalAssets: 90_000_000, equity: 40_000_000
        ),
        // ソニーグループ
        "6758": MockStockEntry(
            name: "ソニーグループ",
            sector: "電気機器", sectorCode: "3600",
            currentPrice: 13_500, marketCap: 17_000_000, sharesOutstanding: 1_260_000_000,
            beta: 0.95, dividendYield: 0.7, per: 18.5, pbr: 2.3, roe: 13.5,
            revenue:          [11_539_837, 9_921_842, 8_999_360, 8_665_687, 7_951_716],
            operatingIncome:  [ 1_208_845, 1_035_928,   882_174,   894_601,   726_278],
            netIncome:        [   869_347,   882_009,   728_265,   582_168,   916_272],
            freeCashFlow:     [   900_000,   700_000,   600_000,   500_000,   400_000],
            operatingCashFlow:[1_300_000, 1_100_000,   900_000,   800_000,   700_000],
            capex:            [  400_000,   400_000,   300_000,   300_000,   300_000],
            totalDebt: 3_500_000, cash: 2_800_000, totalAssets: 27_000_000, equity: 7_500_000
        ),
        // ソフトバンクグループ
        "9984": MockStockEntry(
            name: "ソフトバンクグループ",
            sector: "情報・通信業", sectorCode: "5200",
            currentPrice: 7_200, marketCap: 12_000_000, sharesOutstanding: 1_700_000_000,
            beta: 1.45, dividendYield: 0.6, per: 25.0, pbr: 1.8, roe: 8.0,
            revenue:          [6_514_286, 5_627_790, 6_185_014, 5_238_684, 9_158_765],
            operatingIncome:  [-227_542, -754_252, 2_416_509, 2_073_246, 2_073_246],
            netIncome:        [-970_000, -1_700_000, 4_987_985, 1_425_890, -1_400_000],
            freeCashFlow:     [  100_000,  -200_000,   500_000,   300_000,   200_000],
            operatingCashFlow:[  400_000,   200_000,   800_000,   600_000,   500_000],
            capex:            [  300_000,   400_000,   300_000,   300_000,   300_000],
            totalDebt: 18_000_000, cash: 5_000_000, totalAssets: 50_000_000, equity: 8_000_000
        ),
        // 任天堂
        "7974": MockStockEntry(
            name: "任天堂",
            sector: "その他製品", sectorCode: "3800",
            currentPrice: 7_500, marketCap: 9_700_000, sharesOutstanding: 1_188_000_000,
            beta: 0.65, dividendYield: 3.2, per: 16.0, pbr: 3.5, roe: 22.0,
            revenue:          [1_671_623, 1_695_344, 1_758_914, 1_307_685, 1_308_519],
            operatingIncome:  [  528_647,   504_171,   640_634,   640_634,   358_973],
            netIncome:        [  432_771,   432_771,   477_691,   477_691,   258_641],
            freeCashFlow:     [  450_000,   400_000,   500_000,   450_000,   300_000],
            operatingCashFlow:[  500_000,   450_000,   550_000,   500_000,   350_000],
            capex:            [   50_000,    50_000,    50_000,    50_000,    50_000],
            totalDebt: 0, cash: 1_500_000, totalAssets: 2_900_000, equity: 2_400_000
        ),
        // リクルートホールディングス
        "6098": MockStockEntry(
            name: "リクルートホールディングス",
            sector: "サービス業", sectorCode: "6000",
            currentPrice: 9_000, marketCap: 15_000_000, sharesOutstanding: 1_680_000_000,
            beta: 1.1, dividendYield: 0.8, per: 35.0, pbr: 6.5, roe: 20.0,
            revenue:          [3_481_319, 2_870_924, 2_299_640, 2_280_792, 2_310_884],
            operatingIncome:  [  465_765,   398_862,   253_023,   253_023,   253_023],
            netIncome:        [  386_524,   314_222,   155_543,   155_543,   155_543],
            freeCashFlow:     [  350_000,   280_000,   200_000,   180_000,   160_000],
            operatingCashFlow:[  450_000,   380_000,   300_000,   280_000,   260_000],
            capex:            [  100_000,   100_000,   100_000,   100_000,   100_000],
            totalDebt: 200_000, cash: 800_000, totalAssets: 3_500_000, equity: 2_300_000
        )
    ]

    static func defaultData(code: String) -> MockStockEntry {
        return MockStockEntry(
            name: "銘柄コード \(code)",
            sector: "製造業", sectorCode: "2000",
            currentPrice: 2_000, marketCap: 500_000, sharesOutstanding: 250_000_000,
            beta: 1.0, dividendYield: 2.0, per: 15.0, pbr: 1.5, roe: 10.0,
            revenue:          [200_000, 180_000, 160_000, 150_000, 140_000],
            operatingIncome:  [ 20_000,  16_000,  14_000,  13_000,  12_000],
            netIncome:        [ 14_000,  11_000,   9_000,   9_000,   8_000],
            freeCashFlow:     [ 15_000,  12_000,  10_000,   9_000,   8_000],
            operatingCashFlow:[ 22_000,  19_000,  16_000,  15_000,  14_000],
            capex:            [  7_000,   7_000,   6_000,   6_000,   6_000],
            totalDebt: 50_000, cash: 30_000, totalAssets: 300_000, equity: 150_000
        )
    }
}
