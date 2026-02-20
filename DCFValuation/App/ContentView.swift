import SwiftUI

struct ContentView: View {
    @EnvironmentObject var viewModel: DCFViewModel

    var body: some View {
        NavigationStack {
            ZStack {
                switch viewModel.appState {
                case .home:
                    HomeView(viewModel: viewModel)
                        .transition(.opacity)

                case .loading(let message):
                    LoadingView(message: viewModel.loadingMessage.isEmpty ? message : viewModel.loadingMessage)
                        .transition(.opacity)

                case .result:
                    ResultsView(viewModel: viewModel)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)
                        ))

                case .error(let message):
                    ErrorView(message: message, onRetry: { viewModel.reset() })
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: viewModel.hasResult)
            .navigationTitle("")
            .navigationBarHidden(viewModel.appState.isHome)
        }
        .tint(.cyan)
    }
}

// MARK: - Error View
struct ErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.1, blue: 0.25), Color(red: 0.15, green: 0.05, blue: 0.1)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ).ignoresSafeArea()

            VStack(spacing: 24) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom)
                    )

                VStack(spacing: 8) {
                    Text("データ取得エラー")
                        .font(.title2.bold())
                        .foregroundColor(.white)
                    Text(message)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }

                Button(action: onRetry) {
                    Label("もう一度試す", systemImage: "arrow.counterclockwise")
                        .font(.headline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(
                            LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing)
                        )
                        .cornerRadius(14)
                }
            }
        }
    }
}

// MARK: - AppState Extension
extension AppState {
    var isHome: Bool {
        if case .home = self { return true }
        return false
    }
}
