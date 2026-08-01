import Foundation
import SwiftUI

// MARK: - Double Formatting Extensions
extension Double {

    /// 株価表示用: 1,234円 形式
    func toCurrencyString() -> String {
        if self == 0 { return "--" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = abs(self) < 100 ? 1 : 0
        formatter.minimumFractionDigits = 0
        let formatted = formatter.string(from: NSNumber(value: self)) ?? String(format: "%.0f", self)
        return "¥\(formatted)"
    }

    /// 百万円単位の数値を読みやすい形式に: 1,234百万円 → 12.3億円 など
    /// (1億円 = 100百万円, 1兆円 = 1,000,000百万円)
    func toMillionsString() -> String {
        if self == 0 { return "--" }
        let absVal = abs(self)
        let sign = self < 0 ? "-" : ""
        if absVal >= 1_000_000 {        // 1兆円以上
            return "\(sign)\(String(format: "%.1f", absVal / 1_000_000))兆円"
        } else if absVal >= 10_000 {    // 100億円以上
            return "\(sign)\(String(format: "%.0f", absVal / 100))億円"
        } else if absVal >= 100 {       // 1億円以上
            return "\(sign)\(String(format: "%.1f", absVal / 100))億円"
        } else {
            return "\(sign)\(String(format: "%.0f", absVal))百万円"
        }
    }

    /// パーセント表示
    func toPercentString(decimals: Int = 1) -> String {
        String(format: "%.\(decimals)f%%", self)
    }

    /// 株数 (大きな数)
    func toSharesString() -> String {
        if self == 0 { return "--" }
        if self >= 1_000_000_000 {
            return String(format: "%.2f億株", self / 100_000_000)
        } else if self >= 1_000_000 {
            return String(format: "%.0f万株", self / 10_000)
        }
        return String(format: "%.0f株", self)
    }
}

// MARK: - Color Extensions
extension Color {
    static let dcfBackground = Color(red: 0.07, green: 0.10, blue: 0.18)
    static let dcfCard = Color(red: 0.10, green: 0.14, blue: 0.25)
    static let dcfBorder = Color.white.opacity(0.12)
    static let dcfTextSecondary = Color.white.opacity(0.6)
    static let dcfPositive = Color.green
    static let dcfNegative = Color(red: 0.9, green: 0.2, blue: 0.2)
    static let dcfAccent = Color.cyan
}

// MARK: - View Extensions
extension View {
    func cardStyle(padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .background(Color.dcfCard)
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.dcfBorder, lineWidth: 1))
    }

    func glassCard(opacity: Double = 0.07, cornerRadius: CGFloat = 16) -> some View {
        self
            .background(Color.white.opacity(opacity))
            .cornerRadius(cornerRadius)
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }
}

// MARK: - String Extensions
extension String {
    var isValidStockCode: Bool {
        let trimmed = self.trimmingCharacters(in: .whitespaces)
        return trimmed.count >= 4 && trimmed.count <= 6 && trimmed.allSatisfy({ $0.isNumber })
    }
}
