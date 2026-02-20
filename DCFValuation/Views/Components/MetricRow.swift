import SwiftUI

struct MetricRow: View {
    let label: String
    let value: String
    var highlight: Bool = false
    var highlightColor: Color = .cyan
    var icon: String? = nil

    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.5))
                    .frame(width: 16)
            }
            Text(label)
                .font(.subheadline)
                .foregroundColor(.white.opacity(highlight ? 0.9 : 0.65))
            Spacer()
            Text(value)
                .font(highlight ? .subheadline.bold() : .subheadline)
                .foregroundColor(highlight ? highlightColor : .white)
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 4)
        .background(highlight ? highlightColor.opacity(0.08) : Color.clear)
        .cornerRadius(6)
    }
}

// MARK: - Metric Card (standalone, larger)
struct MetricCard: View {
    let label: String
    let value: String
    let color: Color
    var subValue: String? = nil

    var body: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.6))
                .multilineTextAlignment(.center)
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(color)
            if let sub = subValue {
                Text(sub)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.1))
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.3), lineWidth: 1))
    }
}
