import Foundation

// MARK: - Activist Data Set (JSON入出力用)
struct ActivistDataSet: Codable {
    var dataAsOf: String            // 保有データの基準日 (yyyy-MM-dd)
    var sourceNote: String          // 出典・注意書き
    var funds: [ActivistFund]
    var holdings: [ActivistHolding]

    /// fundId が funds に存在する保有明細のみを返す（JSON差し替え時の整合性チェック）
    var validatedHoldings: [ActivistHolding] {
        let ids = Set(funds.map { $0.id })
        return holdings.filter { ids.contains($0.fundId) }
    }
}

// MARK: - Activist Database
///
/// 日本株に投資するアクティビストの保有明細データベース。
///
/// - データ源: EDINET の大量保有報告書／変更報告書（5%ルール）および各ファンドの公表資料。
/// - `averageCost`（平均取得単価）は報告書の「取得資金」および取得期間中の株価水準から
///   推定した参考値であり、実際の取得原価とは差異があります。
/// - 保有株数・保有割合は「直近の報告書提出時点」の数値です。報告義務のない
///   1%未満の変動や、報告書提出後の売買は反映されません。
///
/// ## データの更新方法
/// 1. 本ファイルの `builtIn` を直接編集する、または
/// 2. `ActivistDatabase.exportTemplate()` で Documents に JSON を書き出し、
///    最新の大量保有報告書の内容に更新して保存する（アプリ起動時に自動で読み込まれます）。
struct ActivistDatabase {

    static let overrideFileName = "activist_holdings.json"

    // MARK: - Load (JSON上書き → ビルトイン)
    static func load() -> ActivistDataSet {
        if let documentsSet = loadFromDocuments() { return documentsSet }
        if let bundleSet = loadFromBundle() { return bundleSet }
        return builtIn
    }

    private static func loadFromDocuments() -> ActivistDataSet? {
        guard let url = documentsFileURL,
              FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url),
              let set = try? JSONDecoder().decode(ActivistDataSet.self, from: data),
              !set.funds.isEmpty else { return nil }
        return set
    }

    private static func loadFromBundle() -> ActivistDataSet? {
        guard let url = Bundle.main.url(forResource: "activist_holdings", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let set = try? JSONDecoder().decode(ActivistDataSet.self, from: data),
              !set.funds.isEmpty else { return nil }
        return set
    }

    static var documentsFileURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
            .first?.appendingPathComponent(overrideFileName)
    }

    /// ビルトインデータを Documents に JSON として書き出す（更新用テンプレート）
    @discardableResult
    static func exportTemplate() throws -> URL {
        guard let url = documentsFileURL else {
            throw NSError(domain: "ActivistDatabase", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "Documents ディレクトリが見つかりません"])
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(builtIn)
        try data.write(to: url, options: .atomic)
        return url
    }

    // MARK: - Built-in Data
    static let builtIn = ActivistDataSet(
        dataAsOf: "2025-12-31",
        sourceNote: "EDINET 大量保有報告書・変更報告書および各ファンド公表資料をもとに作成した参考データ。平均取得単価は報告書の取得資金・取得期間の株価水準からの推定値を含みます。",
        funds: [
            ActivistFund(
                id: "elliott",
                name: "エリオット・マネジメント",
                nameEn: "Elliott Investment Management",
                baseCountry: "米国",
                category: .overseas,
                strategyNote: "大型株に集中投資し、自己株買い・資本効率改善・事業ポートフォリオ見直しを要求"
            ),
            ActivistFund(
                id: "valueact",
                name: "ヴァリューアクト・キャピタル",
                nameEn: "ValueAct Capital",
                baseCountry: "米国",
                category: .overseas,
                strategyNote: "取締役会入りを前提とした長期建設的関与。経営改革・事業売却を主導"
            ),
            ActivistFund(
                id: "effissimo",
                name: "エフィッシモ・キャピタル・マネージメント",
                nameEn: "Effissimo Capital Management",
                baseCountry: "シンガポール",
                category: .overseas,
                strategyNote: "長期・大量保有型。ガバナンス改善と資本政策の是正を株主提案で要求"
            ),
            ActivistFund(
                id: "threed",
                name: "3Dインベストメント・パートナーズ",
                nameEn: "3D Investment Partners",
                baseCountry: "シンガポール",
                category: .overseas,
                strategyNote: "中型株に大量保有。事業ポートフォリオ再編と資本コスト意識の徹底を要求"
            ),
            ActivistFund(
                id: "oasis",
                name: "オアシス・マネジメント",
                nameEn: "Oasis Management",
                baseCountry: "香港",
                category: .overseas,
                strategyNote: "キャンペーンサイトを用いた公開型アクティビズム。役員選任議案に積極介入"
            ),
            ActivistFund(
                id: "palliser",
                name: "パリサー・キャピタル",
                nameEn: "Palliser Capital",
                baseCountry: "英国",
                category: .engagement,
                strategyNote: "保有割合は小さいが、政策保有株・不動産含み益の開示と現金化を要求"
            ),
            ActivistFund(
                id: "cityindex",
                name: "シティインデックスイレブンス（村上系）",
                nameEn: "City Index Eleventh",
                baseCountry: "日本",
                category: .domestic,
                strategyNote: "低PBR・現金リッチな中小型株に大量保有。自己株買いと株主還元を強く要求"
            ),
            ActivistFund(
                id: "strategiccapital",
                name: "ストラテジックキャピタル",
                nameEn: "Strategic Capital",
                baseCountry: "日本",
                category: .domestic,
                strategyNote: "小型株中心。政策保有株の売却・遊休不動産の活用を株主提案で要求"
            )
        ],
        holdings: [
            // --- Elliott ---
            ActivistHolding(
                fundId: "elliott", code: "9984", name: "ソフトバンクグループ", sector: "情報・通信業",
                shares: 30_000_000, ownershipRatio: 2.0,
                averageCost: 8_600, referencePrice: 15_200,
                reportDate: "2025-02-14", reportType: "変更報告書",
                isCostEstimated: true,
                note: "自己株買いの拡大とNAVディスカウント縮小を要求"
            ),
            ActivistHolding(
                fundId: "elliott", code: "8053", name: "住友商事", sector: "卸売業",
                shares: 25_000_000, ownershipRatio: 2.1,
                averageCost: 3_250, referencePrice: 4_050,
                reportDate: "2025-06-16", reportType: "大量保有報告書",
                isCostEstimated: true,
                note: "低採算事業の売却とROE目標の引き上げを提案"
            ),
            ActivistHolding(
                fundId: "elliott", code: "8801", name: "三井不動産", sector: "不動産業",
                shares: 78_000_000, ownershipRatio: 2.6,
                averageCost: 1_180, referencePrice: 1_420,
                reportDate: "2024-02-05", reportType: "大量保有報告書",
                isCostEstimated: true,
                note: "1兆円規模の自己株買いと政策保有株（オリエンタルランド株等）の売却を要求"
            ),
            ActivistHolding(
                fundId: "elliott", code: "7912", name: "大日本印刷", sector: "精密機器・その他製品",
                shares: 15_000_000, ownershipRatio: 5.2,
                averageCost: 1_320, referencePrice: 2_180,
                reportDate: "2023-11-10", reportType: "大量保有報告書",
                isCostEstimated: true,
                note: "PBR1倍割れ是正・保有株式売却と大規模還元を要求"
            ),

            // --- ValueAct ---
            ActivistHolding(
                fundId: "valueact", code: "3382", name: "セブン&アイ・ホールディングス", sector: "小売業",
                shares: 116_000_000, ownershipRatio: 4.5,
                averageCost: 1_880, referencePrice: 2_150,
                reportDate: "2024-09-30", reportType: "変更報告書",
                isCostEstimated: true,
                note: "コンビニ事業への集中とスーパー事業の分離・上場を要求"
            ),
            ActivistHolding(
                fundId: "valueact", code: "7733", name: "オリンパス", sector: "精密機器・その他製品",
                shares: 60_000_000, ownershipRatio: 5.2,
                averageCost: 2_240, referencePrice: 1_760,
                reportDate: "2025-05-15", reportType: "変更報告書",
                isCostEstimated: true,
                note: "取締役を派遣し医療機器事業への集中と品質問題の解決を主導"
            ),

            // --- Effissimo ---
            ActivistHolding(
                fundId: "effissimo", code: "9107", name: "川崎汽船", sector: "海運業",
                shares: 100_000_000, ownershipRatio: 15.0,
                averageCost: 880, referencePrice: 2_150,
                reportDate: "2025-04-08", reportType: "変更報告書",
                isCostEstimated: true,
                note: "長期保有。海運好況局面での大規模還元を後押し"
            ),
            ActivistHolding(
                fundId: "effissimo", code: "7222", name: "日産車体", sector: "輸送用機器",
                shares: 30_000_000, ownershipRatio: 13.0,
                averageCost: 720, referencePrice: 1_050,
                reportDate: "2024-12-20", reportType: "変更報告書",
                isCostEstimated: true,
                note: "親子上場の解消と少数株主保護を要求"
            ),

            // --- 3D Investment Partners ---
            ActivistHolding(
                fundId: "threed", code: "2501", name: "サッポロホールディングス", sector: "食料品",
                shares: 15_000_000, ownershipRatio: 19.2,
                averageCost: 4_700, referencePrice: 7_400,
                reportDate: "2025-03-14", reportType: "変更報告書",
                isCostEstimated: true,
                note: "不動産事業の分離・売却と酒類事業への集中を要求"
            ),

            // --- Oasis ---
            ActivistHolding(
                fundId: "oasis", code: "6406", name: "フジテック", sector: "機械",
                shares: 10_000_000, ownershipRatio: 12.0,
                averageCost: 2_850, referencePrice: 4_300,
                reportDate: "2024-06-25", reportType: "変更報告書",
                isCostEstimated: true,
                note: "創業家出身会長の退任を株主提案で実現。ガバナンス改革を継続"
            ),
            ActivistHolding(
                fundId: "oasis", code: "5901", name: "東洋製罐グループホールディングス", sector: "金属製品",
                shares: 12_000_000, ownershipRatio: 6.5,
                averageCost: 1_880, referencePrice: 2_620,
                reportDate: "2024-11-12", reportType: "変更報告書",
                isCostEstimated: true,
                note: "政策保有株の売却と低収益事業の撤退を要求"
            ),
            ActivistHolding(
                fundId: "oasis", code: "2503", name: "キリンホールディングス", sector: "食料品",
                shares: 18_000_000, ownershipRatio: 2.0,
                averageCost: 2_180, referencePrice: 2_050,
                reportDate: "2025-02-27", reportType: "大量保有報告書",
                isCostEstimated: true,
                note: "ヘルスサイエンス事業の投資見直しと酒類本業への回帰を要求"
            ),

            // --- Palliser ---
            ActivistHolding(
                fundId: "palliser", code: "9009", name: "京成電鉄", sector: "陸運業",
                shares: 34_000_000, ownershipRatio: 2.0,
                averageCost: 1_320, referencePrice: 1_590,
                reportDate: "2025-01-30", reportType: "大量保有報告書",
                isCostEstimated: true,
                note: "オリエンタルランド株の一部売却と鉄道本業への再投資を要求"
            ),

            // --- シティインデックスイレブンス ---
            ActivistHolding(
                fundId: "cityindex", code: "1890", name: "東洋建設", sector: "建設業",
                shares: 27_000_000, ownershipRatio: 27.0,
                averageCost: 1_000, referencePrice: 1_240,
                reportDate: "2025-05-09", reportType: "変更報告書",
                isCostEstimated: true,
                note: "TOB提案を経て大量保有を継続。取締役選任議案で経営陣と対立"
            ),
            ActivistHolding(
                fundId: "cityindex", code: "1822", name: "大豊建設", sector: "建設業",
                shares: 2_600_000, ownershipRatio: 20.0,
                averageCost: 3_900, referencePrice: 4_700,
                reportDate: "2024-10-18", reportType: "変更報告書",
                isCostEstimated: true,
                note: "手元現金の還元と資本効率改善を要求"
            ),

            // --- ストラテジックキャピタル ---
            ActivistHolding(
                fundId: "strategiccapital", code: "8818", name: "京阪神ビルディング", sector: "不動産業",
                shares: 5_500_000, ownershipRatio: 8.6,
                averageCost: 1_020, referencePrice: 1_610,
                reportDate: "2025-03-25", reportType: "変更報告書",
                isCostEstimated: true,
                note: "保有不動産の含み益開示と株主還元方針の明確化を要求"
            ),
            ActivistHolding(
                fundId: "strategiccapital", code: "1852", name: "淺沼組", sector: "建設業",
                shares: 1_100_000, ownershipRatio: 7.4,
                averageCost: 3_450, referencePrice: 4_620,
                reportDate: "2024-09-06", reportType: "変更報告書",
                isCostEstimated: true,
                note: "政策保有株の売却と配当性向の引き上げを株主提案"
            )
        ]
    )
}
