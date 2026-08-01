import SwiftUI

// MARK: - Activist Aggregation View
/// アクティビストの日本株投資額・含み益・含み損の集計画面
struct ActivistView: View {
    @StateObject private var viewModel = ActivistViewModel()
    @Environment(\.dismiss) private var dismiss

    /// 銘柄をタップしたときに DCF 分析へ渡すためのコールバック
    var onAnalyzeStock: ((String) -> Void)?

    @State private var exportMessage: String?

    var body: some View {
        ZStack {
            Color.dcfBackground.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    summaryCard
                    gainLossCard
                    categoryCard
                    axisSelector
                    breakdownList
                    topMoversCard
                    disclaimerCard
                }
                .padding(16)
            }
            .refreshable { await viewModel.reloadPrices() }

            if viewModel.isLoading && viewModel.aggregate.holdingCount == 0 {
                loadingOverlay
            }
        }
        .navigationTitle("アクティビスト集計")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("閉じる") { dismiss() }
                    .foregroundColor(.cyan)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 14) {
                    Menu {
                        Picker("並び順", selection: $viewModel.sortOrder) {
                            ForEach(ActivistSortOrder.allCases) { order in
                                Text(order.rawValue).tag(order)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                            .foregroundColor(.cyan)
                    }

                    ShareLink(item: viewModel.csvExport) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundColor(.cyan)
                    }

                    Button {
                        Task { await viewModel.reloadPrices() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(.cyan)
                    }
                    .disabled(viewModel.isLoading)
                }
            }
        }
        .task {
            if viewModel.aggregate.holdingCount == 0 {
                await viewModel.load()
            }
        }
        .alert("保有データの書き出し", isPresented: Binding(
            get: { exportMessage != nil },
            set: { if !$0 { exportMessage = nil } }
        )) {
            Button("OK") { exportMessage = nil }
        } message: {
            Text(exportMessage ?? "")
        }
    }

    // MARK: - Summary Card (投資額 / 評価額 / 含み損益)
    private var summaryCard: some View {
        VStack(spacing: 14) {
            HStack {
                Label("日本株への投資額（取得原価ベース）", systemImage: "yensign.circle.fill")
                    .font(.caption.bold())
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
                if viewModel.isLoading {
                    ProgressView().scaleEffect(0.7).tint(.cyan)
                }
            }

            Text(viewModel.filteredTotalCost.toMillionsString())
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            HStack(spacing: 10) {
                MetricCard(
                    label: "現在評価額",
                    value: viewModel.filteredTotalMarketValue.toMillionsString(),
                    color: .cyan
                )
                MetricCard(
                    label: viewModel.isFilteredGain ? "含み益（ネット）" : "含み損（ネット）",
                    value: (viewModel.filteredTotalPL).toSignedMillionsString(),
                    color: viewModel.isFilteredGain ? .dcfPositive : .dcfNegative,
                    subValue: (viewModel.filteredPLPercent).toSignedPercentString()
                )
            }

            HStack(spacing: 10) {
                miniStat("ファンド", "\(viewModel.filteredFundCount)社")
                miniStat("保有銘柄", "\(viewModel.filteredHoldingCount)件")
                miniStat("含み益/含み損", "\(viewModel.filteredGainCount) / \(viewModel.filteredLossCount)")
            }

            VStack(spacing: 3) {
                Text(viewModel.dataAsOfText)
                Text(viewModel.pricedAtText)
            }
            .font(.system(size: 10))
            .foregroundColor(.white.opacity(0.45))
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .glassCard()
    }

    // MARK: - 含み益 / 含み損 内訳
    private var gainLossCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("含み益・含み損の内訳", systemImage: "arrow.up.arrow.down")
                .font(.subheadline.bold())
                .foregroundColor(.white)

            HStack(spacing: 10) {
                plBox(
                    title: "含み益合計",
                    amount: viewModel.filteredTotalGain,
                    count: viewModel.filteredGainCount,
                    color: .dcfPositive,
                    icon: "arrow.up.right"
                )
                plBox(
                    title: "含み損合計",
                    amount: viewModel.filteredTotalLoss,
                    count: viewModel.filteredLossCount,
                    color: .dcfNegative,
                    icon: "arrow.down.right"
                )
            }

            // 含み益 / 含み損の構成バー
            gainLossBar

            MetricRow(
                label: "ネット含み損益",
                value: "\((viewModel.filteredTotalPL).toSignedMillionsString())（\((viewModel.filteredPLPercent).toSignedPercentString())）",
                highlight: true,
                highlightColor: viewModel.isFilteredGain ? .dcfPositive : .dcfNegative
            )
        }
        .padding(16)
        .glassCard()
    }

    private var gainLossBar: some View {
        let gain = abs(viewModel.filteredTotalGain)
        let loss = abs(viewModel.filteredTotalLoss)
        let total = gain + loss
        return GeometryReader { geo in
            HStack(spacing: 2) {
                if total > 0 {
                    Rectangle()
                        .fill(Color.dcfPositive)
                        .frame(width: geo.size.width * (gain / total))
                    Rectangle()
                        .fill(Color.dcfNegative)
                        .frame(width: geo.size.width * (loss / total))
                } else {
                    Rectangle().fill(Color.white.opacity(0.15))
                }
            }
            .cornerRadius(4)
        }
        .frame(height: 8)
    }

    // MARK: - カテゴリ別（海外 / 国内 / エンゲージ）
    private var categoryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("アクティビスト区分", systemImage: "globe.asia.australia")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                Spacer()
                if viewModel.categoryFilter != nil {
                    Button("フィルタ解除") { viewModel.categoryFilter = nil }
                        .font(.caption)
                        .foregroundColor(.cyan)
                }
            }

            ForEach(viewModel.aggregate.categoryBreakdown) { row in
                Button {
                    viewModel.categoryFilter = (viewModel.categoryFilter == row.category) ? nil : row.category
                } label: {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(row.category.color)
                            .frame(width: 8, height: 8)
                        Text(row.category.rawValue)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.85))
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(row.cost.toMillionsString())
                                .font(.caption.bold())
                                .foregroundColor(.white)
                            Text((row.pl).toSignedMillionsString())
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(row.pl >= 0 ? .dcfPositive : .dcfNegative)
                        }
                        Image(systemName: viewModel.categoryFilter == row.category ? "checkmark.circle.fill" : "circle")
                            .font(.caption)
                            .foregroundColor(viewModel.categoryFilter == row.category ? .cyan : .white.opacity(0.25))
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 8)
                    .background(viewModel.categoryFilter == row.category ? Color.cyan.opacity(0.1) : Color.clear)
                    .cornerRadius(8)
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    // MARK: - 集計軸セレクタ
    private var axisSelector: some View {
        HStack(spacing: 0) {
            ForEach(ActivistBreakdownAxis.allCases) { axis in
                Button {
                    withAnimation { viewModel.axis = axis }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: axis.icon).font(.system(size: 13))
                        Text(axis.rawValue).font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(viewModel.axis == axis ? .cyan : .white.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(viewModel.axis == axis ? Color.cyan.opacity(0.12) : Color.clear)
                }
            }
        }
        .background(Color.white.opacity(0.06))
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.dcfBorder, lineWidth: 1))
    }

    // MARK: - 内訳リスト
    @ViewBuilder
    private var breakdownList: some View {
        switch viewModel.axis {
        case .fund:
            VStack(spacing: 12) {
                ForEach(viewModel.displayFunds) { fundAgg in
                    ActivistFundCard(
                        aggregate: fundAgg,
                        isExpanded: viewModel.isExpanded(fundAgg.fund.id),
                        onToggle: { withAnimation { viewModel.toggleFund(fundAgg.fund.id) } },
                        onAnalyze: onAnalyzeStock
                    )
                }
            }
        case .stock:
            VStack(spacing: 10) {
                ForEach(viewModel.displayStocks) { stock in
                    ActivistStockRow(stock: stock, onAnalyze: onAnalyzeStock)
                }
            }
        case .sector:
            VStack(spacing: 10) {
                ForEach(viewModel.displaySectors) { sector in
                    ActivistSectorRow(sector: sector, totalCost: viewModel.filteredTotalCost)
                }
            }
        }
    }

    // MARK: - 含み益 / 含み損 トップ
    private var topMoversCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("含み損益ランキング（銘柄別）", systemImage: "trophy")
                .font(.subheadline.bold())
                .foregroundColor(.white)

            if !viewModel.topGainers.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("含み益トップ")
                        .font(.caption.bold())
                        .foregroundColor(.dcfPositive)
                    ForEach(viewModel.topGainers) { stock in
                        moverRow(stock)
                    }
                }
            }

            if !viewModel.topLosers.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("含み損トップ")
                        .font(.caption.bold())
                        .foregroundColor(.dcfNegative)
                    ForEach(viewModel.topLosers) { stock in
                        moverRow(stock)
                    }
                }
            }

            if viewModel.topGainers.isEmpty && viewModel.topLosers.isEmpty {
                Text("集計対象の保有銘柄がありません")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(16)
        .glassCard()
    }

    private func moverRow(_ stock: StockAggregate) -> some View {
        HStack(spacing: 8) {
            Text(stock.code)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.cyan)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(Color.cyan.opacity(0.15))
                .cornerRadius(4)
            Text(stock.name)
                .font(.caption)
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(1)
            Spacer()
            Text((stock.totalUnrealizedPL).toSignedMillionsString())
                .font(.caption.bold())
                .foregroundColor(stock.isGain ? .dcfPositive : .dcfNegative)
            Text((stock.unrealizedPLPercent).toSignedPercentString())
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.5))
        }
    }

    // MARK: - Disclaimer
    private var disclaimerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("データについて", systemImage: "info.circle")
                .font(.caption.bold())
                .foregroundColor(.white.opacity(0.7))
            Text(viewModel.sourceNote)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.55))
            Text("・保有株数・保有割合は直近の大量保有報告書／変更報告書提出時点の数値です。\n・平均取得単価は推定値を含むため（取得単価の * 印）、含み損益も概算値となります。\n・† 印の現在値はAPI取得に失敗したため参考株価を使用しています。\n・報告義務のない売買（保有割合1%未満の変動等）は反映されません。\n・投資判断はご自身の責任でお願いします。")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.5))

            Button {
                exportMessage = viewModel.exportJSONTemplate()
            } label: {
                Label("更新用JSONを書き出す", systemImage: "square.and.arrow.down.on.square")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.cyan)
                    .padding(.horizontal, 12).padding(.vertical, 7)
                    .background(Color.cyan.opacity(0.12))
                    .cornerRadius(8)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04))
        .cornerRadius(12)
    }

    private var loadingOverlay: some View {
        VStack(spacing: 12) {
            ProgressView().tint(.cyan).scaleEffect(1.3)
            Text(viewModel.statusMessage)
                .font(.caption)
                .foregroundColor(.white.opacity(0.7))
        }
        .padding(24)
        .background(Color.dcfCard)
        .cornerRadius(16)
    }

    // MARK: - Helpers
    private func miniStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.5))
            Text(value)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.05))
        .cornerRadius(8)
    }

    private func plBox(title: String, amount: Double, count: Int, color: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10))
                Text(title).font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(color)

            Text((amount).toSignedMillionsString())
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text("\(count)銘柄")
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(color.opacity(0.1))
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.3), lineWidth: 1))
    }
}
