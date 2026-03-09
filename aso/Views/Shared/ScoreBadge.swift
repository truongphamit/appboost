import SwiftUI

enum ScoreSemantics {
    case higherIsBetter
    case lowerIsBetter
}

struct ScoreBadge: View {
    let score: Int
    let label: String
    let semantics: ScoreSemantics

    init(_ score: Int, label: String = "", semantics: ScoreSemantics = .lowerIsBetter) {
        self.score = score
        self.label = label
        self.semantics = semantics
    }

    var body: some View {
        HStack(spacing: 4) {
            if !label.isEmpty {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Text("\(score)")
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(color(for: score), in: RoundedRectangle(cornerRadius: 6))
        }
        .accessibilityLabel("\(label.isEmpty ? "Score" : label) \(score) out of 100")
    }

    private func color(for score: Int) -> Color {
        switch semantics {
        case .lowerIsBetter:
            switch score {
            case 0..<20: .green
            case 20..<40: .mint
            case 40..<60: .orange
            case 60..<80: .red
            default: .purple
            }
        case .higherIsBetter:
            switch score {
            case 80...: .green
            case 60..<80: .mint
            case 40..<60: .orange
            case 20..<40: .red
            default: .purple
            }
        }
    }
}
