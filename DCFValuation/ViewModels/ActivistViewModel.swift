import Foundation
import SwiftUI

@MainActor
final class ActivistViewModel: ObservableObject {

    // MARK: - Published State
    @Published var aggregate: ActivistAggregate = .empty
    @Published var isLoading: Bool = false
    @Published var statusMessage: String = ""
    @Published var axis: ActivistBreakdownAxis = .fund
    @Published var sortOrder: ActivistSortOrder = .marketValue
    @Published var categoryFilter: ActivistCategory?
    @Published var expandedFundIds: Set<String> = []

    private let apiService = StockAPIService.shared
    private var dataSet: ActivistDataSet = ActivistDatabase.load()

    // MARK: - Load
    /// 保有明細を読み込み、現在株価を取得して集計する
    func load(refreshPrices: Bool = true) async {
        isLoading = true
        statusMessage = "アクティビスト保有データを読込中..."

        dataSet = ActivistDatabase.load()
        let codes = dataSet.validatedHoldings.map { $0.code }

        // まず参考株価ベースで即座に表示（体感速度のため）
        aggregate = ActivistAggregator.aggregate(dataSet: dataSet)

        if refreshPrices, !codes.isEmpty {
            statusMessage = "現在株価を取得中（\(codes.count)銘柄）..."
            let prices = await apiService.fetchCurrentPrices(codes: codes)
            aggregate = ActivistAggregator.aggregate(dataSet: dataSet, livePrices: prices)
        }

        statusMessage = ""
        isLoading = false
    }

    func reloadPrices() async {
        await load(refreshPrices: true)
    }

    // MARK: - Filtered / Sorted Views
    private var filteredFunds: [FundAggregate] {
        guard let filter = categoryFilter else { return aggregate.funds }
        return aggregate.funds.filter { $0.fund.category == filter }
    }

    var displayFunds: [FundAggregate] {
        ActivistAggregator.sortedFunds(filteredFunds, by: sortOrder)
    }

    var displayStocks: [StockAggregate] {
        let fundIds = Set(filteredFunds.map { $0.fund.id })
        let stocks = aggregate.stocks.compactMap { stock -> StockAggregate? in
            let items = stock.valuations.filter { fundIds.contains($0.fund.id) }
            guard !items.isEmpty else { return nil }
            return StockAggregate(code: stock.code, name: stock.name, sector: stock.sector, valuations: items)
        }
        return ActivistAggregator.sortedStocks(stocks, by: sortOrder)
    }

    var displaySectors: [SectorAggregate] {
        let fundIds = Set(filteredFunds.map { $0.fund.id })
        let sectors = aggregate.sectors.compactMap { sector -> SectorAggregate? in
            let items = sector.valuations.filter { fundIds.contains($0.fund.id) }
            guard !items.isEmpty else { return nil }
            return SectorAggregate(sector: sector.sector, valuations: items)
        }
        return ActivistAggregator.sortedSectors(sectors, by: sortOrder)
    }

    // MARK: - フィルタ適用後の合計値
    var filteredTotalCost: Double { filteredFunds.reduce(0) { $0 + $1.totalCost } }
    var filteredTotalMarketValue: Double { filteredFunds.reduce(0) { $0 + $1.totalMarketValue } }
    var filteredTotalPL: Double { filteredTotalMarketValue - filteredTotalCost }
    var filteredPLPercent: Double {
        guard filteredTotalCost > 0 else { return 0 }
        return filteredTotalPL / filteredTotalCost * 100
    }
    var filteredValuations: [HoldingValuation] { filteredFunds.flatMap { $0.valuations } }
    var filteredTotalGain: Double {
        filteredValuations.filter { $0.isGain }.reduce(0) { $0 + $1.unrealizedPL }
    }
    var filteredTotalLoss: Double {
        filteredValuations.filter { !$0.isGain }.reduce(0) { $0 + $1.unrealizedPL }
    }
    var filteredGainCount: Int { filteredValuations.filter { $0.isGain }.count }
    var filteredLossCount: Int { filteredValuations.filter { !$0.isGain }.count }
    var filteredHoldingCount: Int { filteredValuations.count }
    var filteredFundCount: Int { filteredFunds.count }
    var isFilteredGain: Bool { filteredTotalPL >= 0 }

    /// 含み益／含み損の上位銘柄（フィルタ適用後）
    var topGainers: [StockAggregate] {
        displayStocks.filter { $0.totalUnrealizedPL > 0 }
            .sorted { $0.totalUnrealizedPL > $1.totalUnrealizedPL }
            .prefix(3).map { $0 }
    }

    var topLosers: [StockAggregate] {
        displayStocks.filter { $0.totalUnrealizedPL < 0 }
            .sorted { $0.totalUnrealizedPL < $1.totalUnrealizedPL }
            .prefix(3).map { $0 }
    }

    // MARK: - UI Helpers
    func toggleFund(_ fundId: String) {
        if expandedFundIds.contains(fundId) {
            expandedFundIds.remove(fundId)
        } else {
            expandedFundIds.insert(fundId)
        }
    }

    func isExpanded(_ fundId: String) -> Bool { expandedFundIds.contains(fundId) }

    var dataAsOfText: String {
        "保有データ基準日: \(aggregate.dataAsOf)"
    }

    var pricedAtText: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "M/d HH:mm"
        return "株価: \(formatter.string(from: aggregate.pricedAt))（\(aggregate.priceSourceLabel)）"
    }

    var sourceNote: String { dataSet.sourceNote }

    /// 集計結果をCSV文字列で書き出す（共有シート用）
    var csvExport: String { ActivistAggregator.csv(from: aggregate) }

    /// 保有データを更新用JSONとしてDocumentsに書き出す
    func exportJSONTemplate() -> String {
        do {
            let url = try ActivistDatabase.exportTemplate()
            return "更新用JSONを書き出しました。\n\(url.lastPathComponent) を最新の大量保有報告書の内容に編集して保存すると、次回読込時に反映されます。"
        } catch {
            return "書き出しに失敗しました: \(error.localizedDescription)"
        }
    }
}
