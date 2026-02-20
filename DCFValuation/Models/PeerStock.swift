import Foundation

// MARK: - Peer Stock for Comparison
struct PeerStock: Identifiable {
    let id = UUID()
    var code: String
    var name: String
    var currentPrice: Double
    var marketCap: Double       // 時価総額 (百万円)
    var per: Double             // PER (株価収益率)
    var pbr: Double             // PBR (株価純資産倍率)
    var evEbitda: Double        // EV/EBITDA
    var psr: Double             // PSR (株価売上高倍率)
    var dividendYield: Double   // 配当利回り (%)
    var revenueGrowth: Double   // 売上成長率 (%)
    var operatingMargin: Double // 営業利益率 (%)
    var roe: Double             // ROE (%)
    var roa: Double             // ROA (%)
    var isTarget: Bool          // 分析対象銘柄かどうか

    // 割安度スコア (低いほど割安)
    var relativeValuation: Double {
        let weights: [(Double, Double)] = [
            (per / 15.0, 0.3),
            (pbr / 1.0, 0.2),
            (evEbitda / 8.0, 0.3),
            (psr / 1.0, 0.2)
        ]
        return weights.reduce(0) { $0 + $1.0 * $1.1 }
    }
}

// MARK: - Peer Comparison Summary
struct PeerComparisonSummary {
    var targetStock: PeerStock
    var peers: [PeerStock]

    var allStocks: [PeerStock] { [targetStock] + peers }

    var medianPER: Double {
        let values = peers.map(\.per).filter { $0 > 0 }.sorted()
        guard !values.isEmpty else { return 0 }
        let mid = values.count / 2
        return values.count % 2 == 0 ? (values[mid - 1] + values[mid]) / 2 : values[mid]
    }

    var medianPBR: Double {
        let values = peers.map(\.pbr).filter { $0 > 0 }.sorted()
        guard !values.isEmpty else { return 0 }
        let mid = values.count / 2
        return values.count % 2 == 0 ? (values[mid - 1] + values[mid]) / 2 : values[mid]
    }

    var medianEVEBITDA: Double {
        let values = peers.map(\.evEbitda).filter { $0 > 0 }.sorted()
        guard !values.isEmpty else { return 0 }
        let mid = values.count / 2
        return values.count % 2 == 0 ? (values[mid - 1] + values[mid]) / 2 : values[mid]
    }

    // 業界平均に基づく理論株価（PER基準）
    var impliedPriceByPER: Double {
        guard medianPER > 0, targetStock.per > 0 else { return 0 }
        return targetStock.currentPrice * (medianPER / targetStock.per)
    }

    // 業界平均に基づく理論株価（PBR基準）
    var impliedPriceByPBR: Double {
        guard medianPBR > 0, targetStock.pbr > 0 else { return 0 }
        return targetStock.currentPrice * (medianPBR / targetStock.pbr)
    }
}
