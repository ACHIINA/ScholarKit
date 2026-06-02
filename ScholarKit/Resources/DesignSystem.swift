import SwiftUI

// MARK: - Brand Colors
extension Color {
    static let skIndigo   = Color(red: 0.31, green: 0.27, blue: 0.90)   // メインカラー
    static let skNavy     = Color(red: 0.11, green: 0.13, blue: 0.33)   // 濃い見出し
    static let skSlate    = Color(red: 0.44, green: 0.47, blue: 0.56)   // サブテキスト
    static let skInk      = Color(red: 0.07, green: 0.09, blue: 0.15)
    static let skBlue     = Color(red: 0.15, green: 0.39, blue: 0.92)
    static let skTeal     = Color(red: 0.06, green: 0.46, blue: 0.43)
    static let skAmber    = Color(red: 0.71, green: 0.33, blue: 0.04)
    static let skRose     = Color(red: 0.75, green: 0.07, blue: 0.24)
    static let skSurface  = Color(.systemBackground)
    static let skGrouped  = Color(.systemGroupedBackground)
    static let skLine     = Color(.separator).opacity(0.45)
}

// MARK: - Feature Card Colors (AI Hub 用)
struct FeatureColor {
    let bg: Color
    let icon: Color
}

extension FeatureColor {
    static let timeline  = FeatureColor(bg: Color(red: 0.93, green: 0.91, blue: 1.00), icon: .skIndigo)
    static let person    = FeatureColor(bg: Color(red: 0.91, green: 0.96, blue: 1.00), icon: Color(red: 0.18, green: 0.55, blue: 0.93))
    static let bookshelf = FeatureColor(bg: Color(red: 0.92, green: 0.98, blue: 0.93), icon: Color(red: 0.14, green: 0.65, blue: 0.30))
    static let rename    = FeatureColor(bg: Color(red: 1.00, green: 0.95, blue: 0.89), icon: Color(red: 0.88, green: 0.49, blue: 0.11))
    static let library   = FeatureColor(bg: Color(red: 0.98, green: 0.91, blue: 0.92), icon: Color(red: 0.80, green: 0.18, blue: 0.25))
    static let calendar  = FeatureColor(bg: Color(red: 0.90, green: 0.96, blue: 0.97), icon: Color(red: 0.10, green: 0.63, blue: 0.70))
    static let support   = FeatureColor(bg: Color(red: 0.96, green: 0.93, blue: 1.00), icon: Color(red: 0.55, green: 0.33, blue: 0.92))
}

// MARK: - ArchiveItem type colors
extension ArchiveItemType {
    var color: Color {
        switch self {
        case .paper:     return .skIndigo
        case .primary:   return Color(red: 0.88, green: 0.49, blue: 0.11)
        case .data:      return Color(red: 0.10, green: 0.63, blue: 0.70)
        case .newspaper: return Color(red: 0.80, green: 0.18, blue: 0.25)
        case .other:     return .skSlate
        }
    }
}

// MARK: - Card modifier
struct CardModifier: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2)
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        modifier(CardModifier(padding: padding))
    }
}

// MARK: - Research workspace components
struct SKMetricTile: View {
    let title: String
    let value: String
    let icon: String
    var color: Color = .skBlue

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 1) {
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.skLine, lineWidth: 1)
        )
    }
}

struct SKSectionHeader: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 6)
    }
}

struct SKMetaChip: View {
    let text: String
    var color: Color = .skSlate

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .foregroundStyle(color)
            .background(color.opacity(0.11), in: Capsule())
    }
}

struct SKQuickAction: View {
    let title: String
    let icon: String
    var color: Color = .skBlue

    var body: some View {
        VStack(spacing: 7) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.12), in: Circle())
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 82)
        .background(Color.skSurface, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.skLine, lineWidth: 1)
        )
    }
}
