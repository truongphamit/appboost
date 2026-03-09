import SwiftUI

enum ASOColors {
    static func forScore(_ score: Int, semantics: ScoreSemantics) -> Color {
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

    static func forOpportunity(_ score: Double) -> Color {
        if score >= 70 { return .green }
        if score >= 50 { return .orange }
        return .red
    }

    static func forOverlap(_ percentage: Double) -> Color {
        if percentage >= 80 { return .red }
        if percentage >= 60 { return .orange }
        return .yellow
    }

    static func forSentiment(_ sentiment: String) -> Color {
        switch sentiment.lowercased() {
        case "positive": .green
        case "negative": .red
        default: .gray
        }
    }

    static func forCharacterCount(ratio: Double, isOver: Bool) -> Color {
        if isOver { return .red }
        if ratio >= 0.9 { return .orange }
        if ratio >= 0.7 { return .yellow }
        return .green
    }

    static func forDifficultyBar(_ score: Double) -> Color {
        if score >= 70 { return .red }
        if score >= 40 { return .orange }
        return .green
    }

    static func forOpportunityBar(_ score: Double) -> Color {
        if score >= 70 { return .green }
        if score >= 50 { return .blue }
        if score >= 30 { return .orange }
        return .red
    }
}
