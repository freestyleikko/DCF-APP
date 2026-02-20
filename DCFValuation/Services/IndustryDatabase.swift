import Foundation

// MARK: - Industry Database
struct IndustryDatabase {

    // MARK: - Get Industry Adjustment for a given sector code
    static func adjustment(for sectorCode: String, sectorName: String) -> IndustryAdjustment {
        return adjustments[sectorCode] ?? defaultAdjustment(sectorName: sectorName)
    }

    // MARK: - Get Peer Stocks for comparison
    static func peers(for sectorCode: String, excludeCode: String) -> [PeerStock] {
        let sectorPeers = peerDatabase[sectorCode] ?? peerDatabase["2000"]!
        return sectorPeers.filter { $0.code != excludeCode }
    }

    // MARK: - Industry Adjustments by TSE Sector Code
    private static let adjustments: [String: IndustryAdjustment] = [
        // 水産・農林業
        "0050": IndustryAdjustment(sectorName: "水産・農林業",
            growthAdjustment: -1.0, waccAdjustment: 0.0, terminalGrowthRate: 1.0,
            industryOutlook: "人口増加・食料需要増で安定成長",
            keyRisks: ["気候変動", "漁獲規制強化", "円高"],
            keyOpportunities: ["スマート農業", "水産養殖技術革新", "海外展開"]),

        // 鉱業
        "1050": IndustryAdjustment(sectorName: "鉱業",
            growthAdjustment: -2.0, waccAdjustment: 1.5, terminalGrowthRate: 0.5,
            industryOutlook: "エネルギー転換で長期的には縮小",
            keyRisks: ["脱炭素規制", "資源価格変動", "環境規制"],
            keyOpportunities: ["レアメタル需要", "再生可能エネルギー転換"]),

        // 建設業
        "1350": IndustryAdjustment(sectorName: "建設業",
            growthAdjustment: 0.5, waccAdjustment: 0.0, terminalGrowthRate: 1.5,
            industryOutlook: "インフラ老朽化更新需要で堅調",
            keyRisks: ["人手不足", "建設コスト上昇", "公共工事予算削減"],
            keyOpportunities: ["DX・自動化", "海外インフラ案件", "防災需要"]),

        // 食料品
        "2050": IndustryAdjustment(sectorName: "食料品",
            growthAdjustment: 1.0, waccAdjustment: -0.5, terminalGrowthRate: 2.0,
            industryOutlook: "海外展開・プレミアム化で成長継続",
            keyRisks: ["原材料価格上昇", "円安", "食品安全問題"],
            keyOpportunities: ["アジア市場開拓", "健康食品ブーム", "EC強化"]),

        // 繊維製品
        "2100": IndustryAdjustment(sectorName: "繊維製品",
            growthAdjustment: -1.0, waccAdjustment: 0.5, terminalGrowthRate: 1.0,
            industryOutlook: "競争激化・コスト圧力が続く",
            keyRisks: ["海外安値競争", "素材コスト上昇", "需要低迷"],
            keyOpportunities: ["高機能素材", "サステナビリティ対応", "スポーツウェア"]),

        // 化学
        "2300": IndustryAdjustment(sectorName: "化学",
            growthAdjustment: 1.5, waccAdjustment: 0.0, terminalGrowthRate: 1.5,
            industryOutlook: "半導体・EV関連材料で成長期待",
            keyRisks: ["エネルギーコスト", "環境規制", "中国競合"],
            keyOpportunities: ["半導体材料", "電池材料", "バイオ・機能性材料"]),

        // 医薬品
        "2550": IndustryAdjustment(sectorName: "医薬品",
            growthAdjustment: 3.0, waccAdjustment: 0.5, terminalGrowthRate: 2.5,
            industryOutlook: "高齢化・革新的医薬品で中長期成長",
            keyRisks: ["薬価改定", "研究開発失敗リスク", "後発薬参入"],
            keyOpportunities: ["バイオ医薬品", "デジタル医療", "グローバル展開"]),

        // 電気機器
        "3600": IndustryAdjustment(sectorName: "電気機器",
            growthAdjustment: 4.0, waccAdjustment: 0.5, terminalGrowthRate: 2.0,
            industryOutlook: "DX・AI・EVで高成長期待",
            keyRisks: ["半導体不足", "中国競合", "円高リスク"],
            keyOpportunities: ["AI/データセンター", "EV・自動化", "半導体装置"]),

        // 輸送用機器
        "3700": IndustryAdjustment(sectorName: "輸送用機器",
            growthAdjustment: 2.0, waccAdjustment: 0.0, terminalGrowthRate: 1.5,
            industryOutlook: "EV転換期の競争激化、中期は変動大",
            keyRisks: ["EV化への対応コスト", "中国BEV競合", "半導体調達"],
            keyOpportunities: ["ハイブリッド技術", "自動運転", "水素燃料電池"]),

        // 精密機器
        "3800": IndustryAdjustment(sectorName: "精密機器・その他製品",
            growthAdjustment: 3.0, waccAdjustment: 0.0, terminalGrowthRate: 2.0,
            industryOutlook: "高付加価値製品・海外展開で安定成長",
            keyRisks: ["需要サイクル変動", "円高", "技術陳腐化"],
            keyOpportunities: ["医療機器", "産業用ロボット", "ゲーム・IP"]),

        // 情報・通信業
        "5200": IndustryAdjustment(sectorName: "情報・通信業",
            growthAdjustment: 5.0, waccAdjustment: 0.5, terminalGrowthRate: 3.0,
            industryOutlook: "AI・クラウド・DXで高成長継続",
            keyRisks: ["競争激化", "サイバーセキュリティ", "規制リスク"],
            keyOpportunities: ["生成AI", "クラウド移行", "DX推進"]),

        // 卸売業
        "6050": IndustryAdjustment(sectorName: "卸売業",
            growthAdjustment: 1.0, waccAdjustment: 0.0, terminalGrowthRate: 1.5,
            industryOutlook: "商社機能強化・デジタル化で変革期",
            keyRisks: ["中抜き", "資源価格", "地政学リスク"],
            keyOpportunities: ["投資事業拡大", "サプライチェーン再構築", "脱炭素"]),

        // 小売業
        "6100": IndustryAdjustment(sectorName: "小売業",
            growthAdjustment: 1.5, waccAdjustment: 0.0, terminalGrowthRate: 1.5,
            industryOutlook: "EC・インバウンド需要で底堅い",
            keyRisks: ["人件費上昇", "EC競合", "消費低迷"],
            keyOpportunities: ["EC強化", "インバウンド", "PB商品拡大"]),

        // サービス業
        "6050s": IndustryAdjustment(sectorName: "サービス業",
            growthAdjustment: 4.0, waccAdjustment: 0.5, terminalGrowthRate: 2.5,
            industryOutlook: "人材・IT・プラットフォームで高成長",
            keyRisks: ["人材競争", "景気後退", "規制強化"],
            keyOpportunities: ["デジタル化", "海外展開", "M&A"]),

        // 銀行業
        "7050": IndustryAdjustment(sectorName: "銀行業",
            growthAdjustment: 1.0, waccAdjustment: -1.0, terminalGrowthRate: 1.0,
            industryOutlook: "金利上昇で収益改善、DXで効率化",
            keyRisks: ["不良債権増加", "フィンテック競合", "低成長"],
            keyOpportunities: ["金利上昇恩恵", "デジタルバンク", "海外事業"]),

        // 不動産業
        "8050": IndustryAdjustment(sectorName: "不動産業",
            growthAdjustment: 1.5, waccAdjustment: 0.5, terminalGrowthRate: 1.5,
            industryOutlook: "都市部需要堅調、金利上昇リスクに注意",
            keyRisks: ["金利上昇", "人口減少", "建設コスト"],
            keyOpportunities: ["データセンター用地", "物流施設", "再開発"]),

        // 電気・ガス業
        "9050": IndustryAdjustment(sectorName: "電気・ガス業",
            growthAdjustment: 0.5, waccAdjustment: -0.5, terminalGrowthRate: 1.0,
            industryOutlook: "エネルギー価格高騰・再エネ転換で変革期",
            keyRisks: ["燃料費変動", "再エネ競合", "規制変更"],
            keyOpportunities: ["再生可能エネルギー", "蓄電池", "スマートグリッド"])
    ]

    private static func defaultAdjustment(sectorName: String) -> IndustryAdjustment {
        IndustryAdjustment(
            sectorName: sectorName.isEmpty ? "製造業" : sectorName,
            growthAdjustment: 0.0, waccAdjustment: 0.0, terminalGrowthRate: 1.5,
            industryOutlook: "業界平均的な成長を想定",
            keyRisks: ["景気後退", "競合激化", "コスト上昇"],
            keyOpportunities: ["海外展開", "デジタル化", "新製品開発"]
        )
    }

    // MARK: - Peer Database by Sector Code
    static let peerDatabase: [String: [PeerStock]] = [
        // 輸送用機器 (自動車)
        "3700": [
            PeerStock(code: "7203", name: "トヨタ自動車",
                currentPrice: 2850, marketCap: 45_000_000,
                per: 10.2, pbr: 1.15, evEbitda: 7.5, psr: 0.8,
                dividendYield: 2.5, revenueGrowth: 8.0, operatingMargin: 11.9, roe: 12.1, roa: 4.2, isTarget: false),
            PeerStock(code: "7267", name: "本田技研工業",
                currentPrice: 1420, marketCap: 7_800_000,
                per: 8.5, pbr: 0.75, evEbitda: 6.2, psr: 0.35,
                dividendYield: 3.5, revenueGrowth: 12.0, operatingMargin: 6.8, roe: 9.5, roa: 3.5, isTarget: false),
            PeerStock(code: "7269", name: "スズキ",
                currentPrice: 1700, marketCap: 2_800_000,
                per: 9.8, pbr: 1.2, evEbitda: 5.8, psr: 0.42,
                dividendYield: 2.2, revenueGrowth: 10.0, operatingMargin: 8.5, roe: 13.2, roa: 5.1, isTarget: false),
            PeerStock(code: "7201", name: "日産自動車",
                currentPrice: 420, marketCap: 1_800_000,
                per: 12.5, pbr: 0.35, evEbitda: 4.2, psr: 0.1,
                dividendYield: 0.0, revenueGrowth: 2.0, operatingMargin: 2.1, roe: -5.2, roa: -1.5, isTarget: false),
            PeerStock(code: "7261", name: "マツダ",
                currentPrice: 1650, marketCap: 980_000,
                per: 8.0, pbr: 0.8, evEbitda: 5.5, psr: 0.25,
                dividendYield: 2.8, revenueGrowth: 6.0, operatingMargin: 5.2, roe: 10.5, roa: 3.8, isTarget: false)
        ],

        // 電気機器
        "3600": [
            PeerStock(code: "6758", name: "ソニーグループ",
                currentPrice: 13500, marketCap: 17_000_000,
                per: 18.5, pbr: 2.3, evEbitda: 9.8, psr: 1.47,
                dividendYield: 0.7, revenueGrowth: 11.0, operatingMargin: 10.5, roe: 13.5, roa: 4.8, isTarget: false),
            PeerStock(code: "6501", name: "日立製作所",
                currentPrice: 14800, marketCap: 11_000_000,
                per: 25.0, pbr: 4.2, evEbitda: 15.5, psr: 1.2,
                dividendYield: 0.8, revenueGrowth: 5.0, operatingMargin: 9.8, roe: 18.0, roa: 6.2, isTarget: false),
            PeerStock(code: "6702", name: "富士通",
                currentPrice: 2900, marketCap: 5_900_000,
                per: 22.0, pbr: 5.8, evEbitda: 12.0, psr: 1.65,
                dividendYield: 1.2, revenueGrowth: 3.0, operatingMargin: 7.5, roe: 28.5, roa: 8.5, isTarget: false),
            PeerStock(code: "6752", name: "パナソニックHD",
                currentPrice: 1250, marketCap: 2_900_000,
                per: 14.0, pbr: 1.0, evEbitda: 6.5, psr: 0.38,
                dividendYield: 2.5, revenueGrowth: 1.0, operatingMargin: 3.5, roe: 7.2, roa: 2.8, isTarget: false),
            PeerStock(code: "6971", name: "京セラ",
                currentPrice: 1700, marketCap: 2_600_000,
                per: 19.0, pbr: 0.95, evEbitda: 9.0, psr: 0.95,
                dividendYield: 2.8, revenueGrowth: 2.0, operatingMargin: 6.0, roe: 5.2, roa: 3.8, isTarget: false)
        ],

        // 情報・通信業
        "5200": [
            PeerStock(code: "9984", name: "ソフトバンクグループ",
                currentPrice: 7200, marketCap: 12_000_000,
                per: 25.0, pbr: 1.8, evEbitda: 18.0, psr: 1.84,
                dividendYield: 0.6, revenueGrowth: 15.0, operatingMargin: 15.0, roe: 8.0, roa: 2.5, isTarget: false),
            PeerStock(code: "9432", name: "日本電信電話(NTT)",
                currentPrice: 160, marketCap: 14_000_000,
                per: 12.0, pbr: 1.5, evEbitda: 7.0, psr: 0.75,
                dividendYield: 3.5, revenueGrowth: 2.0, operatingMargin: 12.0, roe: 13.0, roa: 3.8, isTarget: false),
            PeerStock(code: "9433", name: "KDDI",
                currentPrice: 4800, marketCap: 10_000_000,
                per: 14.5, pbr: 2.5, evEbitda: 8.0, psr: 1.2,
                dividendYield: 3.0, revenueGrowth: 3.0, operatingMargin: 18.0, roe: 18.0, roa: 6.5, isTarget: false),
            PeerStock(code: "4307", name: "野村総合研究所",
                currentPrice: 4200, marketCap: 2_500_000,
                per: 28.0, pbr: 8.0, evEbitda: 18.0, psr: 3.5,
                dividendYield: 1.5, revenueGrowth: 8.0, operatingMargin: 14.0, roe: 30.0, roa: 10.5, isTarget: false),
            PeerStock(code: "4689", name: "LINEヤフー",
                currentPrice: 370, marketCap: 2_700_000,
                per: 22.0, pbr: 3.2, evEbitda: 12.0, psr: 1.5,
                dividendYield: 1.0, revenueGrowth: 6.0, operatingMargin: 10.5, roe: 15.0, roa: 5.0, isTarget: false)
        ],

        // サービス業
        "6000": [
            PeerStock(code: "6098", name: "リクルートHD",
                currentPrice: 9000, marketCap: 15_000_000,
                per: 35.0, pbr: 6.5, evEbitda: 22.0, psr: 4.3,
                dividendYield: 0.8, revenueGrowth: 12.0, operatingMargin: 13.4, roe: 20.0, roa: 7.0, isTarget: false),
            PeerStock(code: "2413", name: "エムスリー",
                currentPrice: 1800, marketCap: 1_200_000,
                per: 45.0, pbr: 12.0, evEbitda: 35.0, psr: 8.0,
                dividendYield: 0.2, revenueGrowth: 8.0, operatingMargin: 22.0, roe: 28.0, roa: 15.0, isTarget: false),
            PeerStock(code: "4755", name: "楽天グループ",
                currentPrice: 850, marketCap: 1_400_000,
                per: 0.0, pbr: 2.5, evEbitda: 15.0, psr: 0.8,
                dividendYield: 0.0, revenueGrowth: 10.0, operatingMargin: -2.0, roe: -18.0, roa: -3.0, isTarget: false),
            PeerStock(code: "4188", name: "三菱ケミカルグループ",
                currentPrice: 950, marketCap: 1_800_000,
                per: 18.0, pbr: 1.2, evEbitda: 8.5, psr: 0.45,
                dividendYield: 3.2, revenueGrowth: 2.0, operatingMargin: 5.5, roe: 7.0, roa: 2.5, isTarget: false)
        ],

        // 製造業 (汎用)
        "2000": [
            PeerStock(code: "6301", name: "小松製作所",
                currentPrice: 4200, marketCap: 4_100_000,
                per: 11.0, pbr: 1.8, evEbitda: 7.5, psr: 1.2,
                dividendYield: 3.0, revenueGrowth: 8.0, operatingMargin: 15.5, roe: 17.0, roa: 7.5, isTarget: false),
            PeerStock(code: "6326", name: "クボタ",
                currentPrice: 2100, marketCap: 2_800_000,
                per: 15.0, pbr: 2.2, evEbitda: 9.0, psr: 1.4,
                dividendYield: 2.2, revenueGrowth: 6.0, operatingMargin: 11.0, roe: 15.0, roa: 6.0, isTarget: false),
            PeerStock(code: "7751", name: "キヤノン",
                currentPrice: 4500, marketCap: 6_200_000,
                per: 14.0, pbr: 1.8, evEbitda: 8.0, psr: 1.6,
                dividendYield: 3.0, revenueGrowth: 3.0, operatingMargin: 13.0, roe: 13.5, roa: 6.5, isTarget: false),
            PeerStock(code: "4901", name: "富士フイルムHD",
                currentPrice: 9800, marketCap: 5_400_000,
                per: 22.0, pbr: 2.5, evEbitda: 12.0, psr: 2.2,
                dividendYield: 1.8, revenueGrowth: 5.0, operatingMargin: 11.5, roe: 12.0, roa: 5.5, isTarget: false)
        ]
    ]

    // MARK: - Sector code inference from sector name
    static func sectorCode(from sectorName: String) -> String {
        let mapping: [String: String] = [
            "水産": "0050", "農林": "0050",
            "鉱業": "1050",
            "建設": "1350",
            "食料": "2050", "食品": "2050",
            "繊維": "2100",
            "化学": "2300",
            "医薬": "2550", "薬品": "2550",
            "石油": "2600",
            "ゴム": "2650",
            "窯業": "2700",
            "鉄鋼": "3050",
            "非鉄": "3100",
            "機械": "3250",
            "電気機器": "3600", "電気": "3600",
            "輸送用機器": "3700", "自動車": "3700",
            "精密": "3800", "その他製品": "3800",
            "電力": "4050", "ガス": "9050",
            "陸運": "4150", "運輸": "4150",
            "海運": "4200",
            "空運": "4250",
            "倉庫": "4300",
            "情報": "5200", "通信": "5200", "IT": "5200",
            "卸売": "6050",
            "小売": "6100",
            "銀行": "7050",
            "証券": "7150",
            "保険": "7200",
            "不動産": "8050",
            "サービス": "6000"
        ]
        for (key, code) in mapping {
            if sectorName.contains(key) { return code }
        }
        return "2000"
    }
}
