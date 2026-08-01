import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: DCFViewModel
    @FocusState private var isFieldFocused: Bool
    @State private var showingSampleCodes = false
    @State private var showingActivist = false

    let sampleCodes: [(String, String)] = [
        ("7203", "トヨタ自動車"),
        ("6758", "ソニーグループ"),
        ("9984", "ソフトバンクG"),
        ("7974", "任天堂"),
        ("6098", "リクルートHD")
    ]

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.1, blue: 0.25), Color(red: 0.1, green: 0.2, blue: 0.4)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    Spacer(minLength: 20)

                    // Header
                    VStack(spacing: 12) {
                        Image(systemName: "chart.bar.xaxis.ascending.badge.clock")
                            .font(.system(size: 60))
                            .foregroundStyle(
                                LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom)
                            )

                        Text("DCF バリュエーター")
                            .font(.largeTitle.bold())
                            .foregroundColor(.white)

                        Text("証券コードを入力して\n理論株価を自動算出")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.7))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 20)

                    // Input Card
                    VStack(spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("証券コード", systemImage: "magnifyingglass")
                                .font(.caption.bold())
                                .foregroundColor(.white.opacity(0.7))

                            HStack(spacing: 12) {
                                TextField("例: 7203", text: $viewModel.searchCode)
                                    .keyboardType(.numberPad)
                                    .focused($isFieldFocused)
                                    .font(.title2.bold())
                                    .foregroundColor(.white)
                                    .tint(.cyan)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                    .background(Color.white.opacity(0.12))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.cyan.opacity(0.5), lineWidth: 1)
                                    )

                                Button(action: startAnalysis) {
                                    Label("分析", systemImage: "waveform.path.ecg.rectangle")
                                        .font(.headline.bold())
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 14)
                                        .background(
                                            LinearGradient(colors: [.cyan, .blue],
                                                           startPoint: .leading, endPoint: .trailing)
                                        )
                                        .cornerRadius(12)
                                }
                                .disabled(viewModel.searchCode.isEmpty)
                                .opacity(viewModel.searchCode.isEmpty ? 0.5 : 1.0)
                            }
                        }

                        // Sample quick picks
                        VStack(alignment: .leading, spacing: 10) {
                            Text("クイック選択")
                                .font(.caption.bold())
                                .foregroundColor(.white.opacity(0.7))

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(sampleCodes, id: \.0) { code, name in
                                    Button(action: {
                                        viewModel.searchCode = code
                                        startAnalysis()
                                    }) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(code)
                                                    .font(.caption.bold())
                                                    .foregroundColor(.cyan)
                                                Text(name)
                                                    .font(.caption2)
                                                    .foregroundColor(.white.opacity(0.8))
                                                    .lineLimit(1)
                                            }
                                            Spacer()
                                            Image(systemName: "arrow.right.circle")
                                                .font(.caption)
                                                .foregroundColor(.white.opacity(0.4))
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(Color.white.opacity(0.08))
                                        .cornerRadius(8)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(Color.white.opacity(0.15), lineWidth: 1)
                                        )
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .padding(.horizontal, 20)

                    // Activist Aggregation Entry
                    activistEntryCard
                        .padding(.horizontal, 20)

                    // Recent Searches
                    if !viewModel.recentSearches.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("最近の検索", systemImage: "clock.arrow.circlepath")
                                .font(.caption.bold())
                                .foregroundColor(.white.opacity(0.6))
                                .padding(.horizontal, 20)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(viewModel.recentSearches, id: \.self) { code in
                                        Button(action: {
                                            viewModel.searchCode = code
                                            startAnalysis()
                                        }) {
                                            Text(code)
                                                .font(.caption.bold())
                                                .foregroundColor(.cyan)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 7)
                                                .background(Color.cyan.opacity(0.15))
                                                .cornerRadius(20)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 20)
                                                        .stroke(Color.cyan.opacity(0.4), lineWidth: 1)
                                                )
                                        }
                                    }
                                }
                                .padding(.horizontal, 20)
                            }
                        }
                    }

                    // Feature Cards
                    VStack(spacing: 12) {
                        featureCard(
                            icon: "function",
                            title: "DCF 3シナリオ分析",
                            desc: "楽観・普通・悲観の3シナリオで\n理論株価を算出"
                        )
                        featureCard(
                            icon: "chart.bar.doc.horizontal",
                            title: "同業他社比較",
                            desc: "PER・PBR・EV/EBITDAなど\n主要指標で業界比較"
                        )
                        featureCard(
                            icon: "building.2.crop.circle",
                            title: "業界トレンド加味",
                            desc: "業界の成長トレンドを自動反映して\n精度の高い計算を実現"
                        )
                        featureCard(
                            icon: "person.2.badge.gearshape",
                            title: "アクティビスト集計",
                            desc: "アクティビストの日本株投資額と\n含み益・含み損を自動集計"
                        )
                    }
                    .padding(.horizontal, 20)

                    Spacer(minLength: 40)
                }
            }
        }
        .onTapGesture { isFieldFocused = false }
        .sheet(isPresented: $showingActivist) {
            NavigationStack {
                ActivistView(onAnalyzeStock: { code in
                    showingActivist = false
                    viewModel.searchCode = code
                    Task { await viewModel.analyzeStock(code: code) }
                })
            }
            .tint(.cyan)
            .preferredColorScheme(.dark)
        }
    }

    // MARK: - Activist Entry Card
    private var activistEntryCard: some View {
        Button(action: { showingActivist = true }) {
            HStack(spacing: 14) {
                Image(systemName: "person.2.badge.gearshape")
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 46, height: 46)
                    .background(
                        LinearGradient(colors: [.purple, .indigo],
                                       startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 3) {
                    Text("アクティビスト日本株集計")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                    Text("投資額（取得原価）・含み益・含み損を\nファンド別／銘柄別／業種別に集計")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.65))
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundColor(.white.opacity(0.5))
            }
            .padding(14)
            .background(Color.white.opacity(0.08))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(LinearGradient(colors: [Color.purple.opacity(0.6), Color.cyan.opacity(0.4)],
                                           startPoint: .leading, endPoint: .trailing), lineWidth: 1)
            )
        }
    }

    private func featureCard(icon: String, title: String, desc: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.cyan)
                .frame(width: 44, height: 44)
                .background(Color.cyan.opacity(0.15))
                .cornerRadius(10)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                Text(desc)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
            Spacer()
        }
        .padding(14)
        .background(Color.white.opacity(0.06))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private func startAnalysis() {
        isFieldFocused = false
        Task {
            await viewModel.analyzeStock(code: viewModel.searchCode)
        }
    }
}
