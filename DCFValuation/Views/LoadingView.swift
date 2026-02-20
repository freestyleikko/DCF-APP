import SwiftUI

struct LoadingView: View {
    let message: String
    @State private var rotation: Double = 0
    @State private var pulse: Bool = false
    @State private var dotCount: Int = 0

    private let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.05, green: 0.1, blue: 0.25), Color(red: 0.1, green: 0.2, blue: 0.4)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            ).ignoresSafeArea()

            VStack(spacing: 36) {
                // Animated Icon
                ZStack {
                    Circle()
                        .stroke(Color.cyan.opacity(0.2), lineWidth: 3)
                        .frame(width: 100, height: 100)

                    Circle()
                        .trim(from: 0, to: 0.75)
                        .stroke(
                            LinearGradient(colors: [.cyan, .blue], startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .frame(width: 100, height: 100)
                        .rotationEffect(.degrees(rotation))

                    Image(systemName: "chart.bar.xaxis.ascending.badge.clock")
                        .font(.system(size: 36))
                        .foregroundStyle(
                            LinearGradient(colors: [.cyan, .blue], startPoint: .top, endPoint: .bottom)
                        )
                        .scaleEffect(pulse ? 1.08 : 1.0)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: pulse)
                }

                VStack(spacing: 12) {
                    Text("分析中" + String(repeating: ".", count: dotCount))
                        .font(.title2.bold())
                        .foregroundColor(.white)
                        .animation(.none, value: dotCount)

                    Text(message)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .transition(.opacity)
                        .id(message)
                }

                // Steps indicator
                VStack(spacing: 8) {
                    stepRow(icon: "network", text: "データ取得中", completed: true)
                    stepRow(icon: "function", text: "DCF計算中", completed: false)
                    stepRow(icon: "chart.bar.doc.horizontal", text: "同業他社比較", completed: false)
                }
                .padding(20)
                .background(Color.white.opacity(0.08))
                .cornerRadius(16)
                .padding(.horizontal, 40)
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            pulse = true
        }
        .onReceive(timer) { _ in
            dotCount = (dotCount + 1) % 4
        }
    }

    private func stepRow(icon: String, text: String, completed: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: completed ? "checkmark.circle.fill" : icon)
                .foregroundColor(completed ? .green : .cyan.opacity(0.6))
                .frame(width: 20)
            Text(text)
                .font(.caption)
                .foregroundColor(completed ? .white : .white.opacity(0.5))
            Spacer()
        }
    }
}
