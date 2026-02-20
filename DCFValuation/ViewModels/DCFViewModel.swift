import Foundation
import SwiftUI

@MainActor
final class DCFViewModel: ObservableObject {

    // MARK: - Published State
    @Published var appState: AppState = .home
    @Published var searchCode: String = ""
    @Published var stockModel: StockModel?
    @Published var dcfResults: [DCFResult] = []
    @Published var peerComparison: PeerComparisonSummary?
    @Published var industryAdj: IndustryAdjustment?
    @Published var loadingMessage: String = ""
    @Published var errorMessage: String = ""
    @Published var selectedScenario: ScenarioType = .base
    @Published var recentSearches: [String] = []

    private let apiService = StockAPIService.shared

    // MARK: - Analyze Stock
    func analyzeStock(code: String) async {
        let cleanCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanCode.isEmpty else { return }

        appState = .loading("データを取得中...")
        loadingMessage = "\(cleanCode) のデータを取得中..."

        do {
            // Step 1: 株式データ取得
            updateLoading("Yahoo Finance からデータ取得中...")
            let stock = try await apiService.fetchStockData(code: cleanCode)

            // Step 2: セクターコード解決
            updateLoading("業界データを分析中...")
            var resolvedStock = stock
            if resolvedStock.info.sectorCode.isEmpty {
                resolvedStock.info.sectorCode = IndustryDatabase.sectorCode(from: resolvedStock.info.sector)
            }

            // Step 3: 業界調整値取得
            let adj = IndustryDatabase.adjustment(
                for: resolvedStock.info.sectorCode,
                sectorName: resolvedStock.info.sector
            )

            // Step 4: DCF計算 (3シナリオ)
            updateLoading("DCF計算中（楽観・普通・悲観）...")
            let results = DCFCalculator.calculate(stock: resolvedStock, industryAdj: adj)

            // Step 5: 同業他社比較
            updateLoading("同業他社比較データを準備中...")
            let peerStocks = IndustryDatabase.peers(
                for: resolvedStock.info.sectorCode,
                excludeCode: cleanCode
            )

            let targetPeer = PeerStock(
                code: resolvedStock.info.code,
                name: resolvedStock.info.name,
                currentPrice: resolvedStock.info.currentPrice,
                marketCap: resolvedStock.info.marketCap,
                per: resolvedStock.info.per,
                pbr: resolvedStock.info.pbr,
                evEbitda: calculateEVEBITDA(stock: resolvedStock),
                psr: calculatePSR(stock: resolvedStock),
                dividendYield: resolvedStock.info.dividendYield,
                revenueGrowth: resolvedStock.financial.averageRevenueGrowth,
                operatingMargin: resolvedStock.financial.averageOperatingMargin,
                roe: resolvedStock.info.roe,
                roa: calculateROA(stock: resolvedStock),
                isTarget: true
            )

            let comparison = PeerComparisonSummary(targetStock: targetPeer, peers: peerStocks)

            // Step 6: UI更新
            self.stockModel = resolvedStock
            self.dcfResults = results
            self.industryAdj = adj
            self.peerComparison = comparison
            self.appState = .result(resolvedStock, results)

            // 最近の検索に追加
            addToRecentSearches(cleanCode)

        } catch {
            self.errorMessage = error.localizedDescription
            self.appState = .error(error.localizedDescription)
        }
    }

    // MARK: - Reset
    func reset() {
        appState = .home
        stockModel = nil
        dcfResults = []
        peerComparison = nil
        industryAdj = nil
        searchCode = ""
    }

    // MARK: - Helpers
    private func updateLoading(_ message: String) {
        loadingMessage = message
    }

    private func calculateEVEBITDA(stock: StockModel) -> Double {
        let ebitda = stock.financial.ebitda.first ?? 0
        guard ebitda > 0 else { return 0 }
        let ev = stock.info.marketCap + stock.financial.netDebt
        return ev / ebitda
    }

    private func calculatePSR(stock: StockModel) -> Double {
        let revenue = stock.financial.revenue.first ?? 0
        guard revenue > 0 else { return 0 }
        return stock.info.marketCap / revenue
    }

    private func calculateROA(stock: StockModel) -> Double {
        guard stock.financial.totalAssets > 0,
              let ni = stock.financial.netIncome.first else { return 0 }
        return (ni / stock.financial.totalAssets) * 100
    }

    private func addToRecentSearches(_ code: String) {
        var searches = recentSearches.filter { $0 != code }
        searches.insert(code, at: 0)
        recentSearches = Array(searches.prefix(5))
    }

    // MARK: - Computed Properties for UI
    var baseResult: DCFResult? {
        dcfResults.first { $0.scenario == .base }
    }

    var optimisticResult: DCFResult? {
        dcfResults.first { $0.scenario == .optimistic }
    }

    var pessimisticResult: DCFResult? {
        dcfResults.first { $0.scenario == .pessimistic }
    }

    var priceRangeMin: Double {
        pessimisticResult?.intrinsicValuePerShare ?? 0
    }

    var priceRangeMax: Double {
        optimisticResult?.intrinsicValuePerShare ?? 0
    }

    var isLoading: Bool {
        if case .loading = appState { return true }
        return false
    }

    var hasResult: Bool {
        if case .result = appState { return true }
        return false
    }
}
