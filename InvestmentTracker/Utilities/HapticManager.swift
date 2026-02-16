import SwiftUI

/// Cross-platform haptic feedback manager.
enum HapticManager {
    static func impact(_ style: ImpactStyle = .medium) {
        #if os(iOS)
        let generator: UIImpactFeedbackGenerator
        switch style {
        case .light:
            generator = UIImpactFeedbackGenerator(style: .light)
        case .medium:
            generator = UIImpactFeedbackGenerator(style: .medium)
        case .heavy:
            generator = UIImpactFeedbackGenerator(style: .heavy)
        }
        generator.impactOccurred()
        #endif
    }

    static func notification(_ type: NotificationType) {
        #if os(iOS)
        let generator = UINotificationFeedbackGenerator()
        switch type {
        case .success:
            generator.notificationOccurred(.success)
        case .warning:
            generator.notificationOccurred(.warning)
        case .error:
            generator.notificationOccurred(.error)
        }
        #endif
    }

    static func selection() {
        #if os(iOS)
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
        #endif
    }

    enum ImpactStyle {
        case light, medium, heavy
    }

    enum NotificationType {
        case success, warning, error
    }
}

/// View modifier for price change animations.
struct PriceChangeAnimation: ViewModifier {
    let value: Double
    @State private var flash = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(flash ? 1.05 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: flash)
            .onChange(of: value) { _, _ in
                flash = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    flash = false
                }
            }
    }
}

extension View {
    func priceChangeAnimation(value: Double) -> some View {
        modifier(PriceChangeAnimation(value: value))
    }
}

/// View modifier for card flip animation.
struct CardFlipModifier: ViewModifier {
    let isFlipped: Bool

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(
                .degrees(isFlipped ? 180 : 0),
                axis: (x: 0, y: 1, z: 0)
            )
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: isFlipped)
    }
}
