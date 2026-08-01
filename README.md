# DCF バリュエーター - iOS/iPadOS アプリ

証券コードを入力するだけで、DCF（ディスカウントキャッシュフロー）分析を自動実行する iPhone/iPad アプリです。

## 主な機能

| 機能 | 説明 |
|------|------|
| 🔍 自動データ収集 | Yahoo Finance API から株価・財務データを自動取得 |
| 📊 DCF 3シナリオ計算 | 楽観・普通・悲観の3シナリオで理論株価を算出 |
| 💹 現在株価との乖離率 | 理論株価 vs 現在株価の差を視覚的に表示 |
| 🏭 業界トレンド反映 | 業種別の成長率・WACC調整を自動適用 |
| 🏢 同業他社比較 | PER・PBR・EV/EBITDA・ROEなどで業界比較 |
| 🎯 アクティビスト集計 | アクティビストの日本株投資額・含み益・含み損をファンド別／銘柄別／業種別に集計 |
| 📱 iPhone/iPad 対応 | ダークモード・レスポンシブ UI |

---

## セットアップ手順

### 必要環境
- macOS 13 (Ventura) 以降
- Xcode 15.0 以降
- iOS 16.0 以降の実機またはシミュレータ

### 手順

1. **リポジトリをクローン**
   ```bash
   git clone <repository-url>
   cd DCF-APP
   ```

2. **Xcode でプロジェクトを開く**
   ```bash
   open DCFValuation.xcodeproj
   ```

3. **Signing & Capabilities を設定**
   - Xcode → DCFValuation ターゲット → Signing & Capabilities
   - Team を自分の Apple Developer Account に設定
   - Bundle Identifier を変更（例: `com.yourname.dcfvaluator`）

4. **ビルドして実行**
   - シミュレータまたは実機を選択して ⌘+R でビルド

---

## アーキテクチャ

```
DCFValuation/
├── App/
│   ├── DCFValuationApp.swift    # @main エントリポイント
│   └── ContentView.swift        # ルートナビゲーション
├── Models/
│   ├── StockData.swift          # 株式・財務データモデル
│   ├── DCFModels.swift          # DCFシナリオ・仮定モデル
│   ├── PeerStock.swift          # 同業他社比較モデル
│   └── ActivistModels.swift     # アクティビスト保有・集計モデル
├── Services/
│   ├── StockAPIService.swift    # Yahoo Finance API クライアント
│   ├── DCFCalculator.swift      # DCF計算エンジン
│   ├── IndustryDatabase.swift   # 業界データ・同業他社DB
│   ├── ActivistDatabase.swift   # アクティビスト保有明細DB (大量保有報告書ベース)
│   └── ActivistAggregator.swift # 投資額・含み損益の集計エンジン
├── ViewModels/
│   ├── DCFViewModel.swift       # メイン ViewModel (MVVM)
│   └── ActivistViewModel.swift  # アクティビスト集計 ViewModel
├── Views/
│   ├── HomeView.swift           # ホーム・検索画面
│   ├── LoadingView.swift        # ローディング画面
│   ├── ResultsView.swift        # 結果タブ画面
│   ├── DCFAnalysisView.swift    # DCF分析タブ
│   ├── PeerComparisonView.swift # 同業他社比較タブ
│   ├── ActivistView.swift       # アクティビスト集計画面
│   └── Components/
│       ├── ScenarioCard.swift   # シナリオカードUI
│       ├── MetricRow.swift      # 指標行コンポーネント
│       └── ActivistCards.swift  # アクティビスト集計カード群
├── Utils/
│   └── Extensions.swift         # Swift/SwiftUI拡張
└── Resources/
    ├── Info.plist
    └── Assets.xcassets
```

---

## DCF 計算ロジック

### WACC (加重平均資本コスト)

```
WACC = (E/V × Ke) + (D/V × Kd × (1 - t))

Ke = Rf + β × ERP   ← CAPM モデル
  Rf  = 1.0%  (日本10年国債利回り)
  ERP = 5.5%  (エクイティリスクプレミアム)
  β   = 個別銘柄のベータ値

Kd = 2.0%    (負債コスト)
t  = 30.0%   (実効税率)
```

### FCF 予測

```
FCF = EBIT × (1 - 税率) + D&A - CapEx - ΔWC

Revenue_t = Revenue_{t-1} × (1 + 成長率_t)
EBIT_t    = Revenue_t × 営業利益率
```

### ターミナルバリュー (Gordon Growth Model)

```
TV = FCF_n × (1 + g) / (WACC - g)
PV_TV = TV / (1 + WACC)^n

g = ターミナル成長率 (業種別)
```

### 理論株価

```
企業価値 (EV) = Σ PV(FCF_t) + PV(TV)
株主価値      = EV - 純有利子負債
理論株価      = 株主価値 / 発行済株式数
乖離率        = (理論株価 - 現在株価) / 現在株価 × 100%
```

---

## 3シナリオの仮定

| 項目 | 楽観 | 普通 | 悲観 |
|------|------|------|------|
| 売上成長率 | 過去平均 × 1.3 | 過去平均 | 過去平均 × 0.7 |
| 営業利益率 | 過去平均 × 1.15 | 過去平均 | 過去平均 × 0.85 |
| WACC | 標準 - 1.0% | 標準 | 標準 + 1.5% |
| ターミナル成長率 | 業種標準 + 0.5% | 業種標準 | 業種標準 - 0.5% |

---

## 対応業種 (業界調整値)

- 情報・通信業 (AI/クラウド): 成長率 +5%, TG 3.0%
- 医薬品 (バイオ・DX): 成長率 +3%, TG 2.5%
- 電気機器 (EV・AI): 成長率 +4%, TG 2.0%
- 輸送用機器 (自動車): 成長率 +2%, TG 1.5%
- 食料品: 成長率 +1%, TG 2.0%
- 建設業: 成長率 +0.5%, TG 1.5%
- 電気・ガス: 成長率 +0.5%, TG 1.0%
- 銀行業: 成長率 +1%, WACC -1%, TG 1.0%
- その他: 成長率 ±0%, TG 1.5%

---

## アクティビスト集計（日本株投資額・含み益・含み損）

ホーム画面の「アクティビスト日本株集計」から利用します。

### 集計ロジック

```
投資額（取得原価） = 保有株数 × 平均取得単価
現在評価額         = 保有株数 × 現在株価（Yahoo Finance からリアルタイム取得）
含み損益           = 現在評価額 - 投資額
含み損益率         = 含み損益 / 投資額 × 100
```

- **含み益合計** … 含み損益がプラスの銘柄のみの合計
- **含み損合計** … 含み損益がマイナスの銘柄のみの合計
- **ネット含み損益** … 全銘柄の合計（含み益 + 含み損）

### 集計軸

| 軸 | 内容 |
|----|------|
| ファンド別 | ファンドごとの投資額・評価額・含み益・含み損。タップで保有明細を展開 |
| 銘柄別 | 同一銘柄を複数ファンドが保有する場合は合算し、加重平均取得単価を算出 |
| 業種別 | 東証33業種ベースで投資額の構成比と含み損益を表示 |
| 区分別 | 海外アクティビスト／国内アクティビスト／エンゲージメント型（タップでフィルタ） |

保有明細の 🩺 ボタンから、その銘柄の DCF 分析へ直接ジャンプできます。
右上の共有ボタンで集計結果を CSV として書き出せます。

### 保有データについて

- 出典: EDINET の**大量保有報告書・変更報告書**（5%ルール）および各ファンドの公表資料
- 保有株数・保有割合は**直近の報告書提出時点**の数値です
- 平均取得単価は報告書の「取得資金」と取得期間の株価水準からの**推定値**（UI 上は `*` 印）
  であるため、含み損益も概算値になります
- 報告義務のない売買（保有割合1%未満の変動など）は反映されません
- 現在株価の取得に失敗した銘柄は参考株価で計算します（UI 上は `†` 印）

### 保有データの更新方法

1. `DCFValuation/Services/ActivistDatabase.swift` の `builtIn` を直接編集する、または
2. アプリの集計画面下部「更新用JSONを書き出す」で `Documents/activist_holdings.json` を生成し、
   最新の大量保有報告書の内容に編集して保存する（次回読込時に自動反映）

JSON のフォーマットは `ActivistDataSet`（`dataAsOf` / `sourceNote` / `funds` / `holdings`）です。
`activist_holdings.json` をアプリバンドルに含めた場合もそちらが優先して読み込まれます。

---

## データソース

- **株価・財務データ**: Yahoo Finance API (`query1.finance.yahoo.com`)
  - 日本株は `{証券コード}.T` 形式 (例: `7203.T`)
  - API 取得失敗時はビルトイン参照データを使用
- **業界データ**: アプリ内蔵データベース
- **同業他社**: 業種別プリセットデータ
- **アクティビスト保有**: EDINET 大量保有報告書・変更報告書ベースの内蔵データ
  （`ActivistDatabase.swift` / `Documents/activist_holdings.json` で更新可能）

> ⚠️ 本アプリの計算結果は参考情報です。投資判断は自己責任でお願いします。

---

## 主要依存フレームワーク

| フレームワーク | 用途 |
|----------------|------|
| SwiftUI | UI全体 |
| Charts (iOS 16+) | FCF予測グラフ |
| Foundation | ネットワーク・データ処理 |

外部ライブラリは **不要** (Swift Package Manager 依存なし)

---

## ライセンス

MIT License
