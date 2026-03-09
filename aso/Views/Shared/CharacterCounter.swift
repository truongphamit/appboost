import SwiftUI

struct CharacterCounter: View {
    let current: Int
    let limit: Int

    var ratio: Double {
        guard limit > 0 else { return 0 }
        return Double(current) / Double(limit)
    }

    var color: Color {
        ASOColors.forCharacterCount(ratio: ratio, isOver: current > limit)
    }

    var body: some View {
        Text("\(current)/\(limit)")
            .font(.caption.monospacedDigit())
            .foregroundStyle(color)
            .fontWeight(current > limit ? .bold : .regular)
            .accessibilityLabel("\(current) of \(limit) characters used")
    }
}
