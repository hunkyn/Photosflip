import SwiftUI
import UIKit

enum Haptics {
    static func select() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func open() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func page() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
}

struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

enum Formatters {
    /// Formats a media duration as m:ss or h:mm:ss.
    static func duration(_ seconds: TimeInterval) -> String {
        let total = max(Int(seconds.rounded()), 0)
        if total >= 3600 {
            return String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
        }
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func items(_ count: Int) -> String {
        "\(count) \(count == 1 ? "item" : "items")"
    }

    static func memories(_ count: Int) -> String {
        "\(count) \(count == 1 ? "memory" : "memories")"
    }
}
