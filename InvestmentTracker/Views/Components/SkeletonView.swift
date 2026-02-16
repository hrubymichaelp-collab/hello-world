import SwiftUI

/// Shimmer loading effect for skeleton views.
struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .overlay(
                LinearGradient(
                    gradient: Gradient(colors: [
                        .clear,
                        Color.white.opacity(0.4),
                        .clear,
                    ]),
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .offset(x: phase)
                .onAppear {
                    withAnimation(.linear(duration: 1.5).repeatForever(autoreverses: false)) {
                        phase = 350
                    }
                }
            )
            .clipped()
    }
}

extension View {
    func shimmer() -> some View {
        modifier(ShimmerModifier())
    }
}

/// Skeleton placeholder for a ticker card.
struct TickerCardSkeleton: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.adaptiveSecondaryBackground(colorScheme))
                    .frame(width: 60, height: 16)

                Spacer()

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.adaptiveSecondaryBackground(colorScheme))
                    .frame(width: 40, height: 16)
            }

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.adaptiveSecondaryBackground(colorScheme))
                .frame(height: 24)

            HStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.adaptiveSecondaryBackground(colorScheme))
                    .frame(width: 80, height: 14)

                Spacer()

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.adaptiveSecondaryBackground(colorScheme))
                    .frame(width: 60, height: 14)
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
        .shimmer()
    }
}

/// Skeleton placeholder for the portfolio summary card.
struct PortfolioSummarySkeleton: View {
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.creamDark.opacity(0.5))
                .frame(width: 120, height: 14)

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.creamDark.opacity(0.5))
                .frame(width: 180, height: 32)

            HStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.creamDark.opacity(0.5))
                    .frame(width: 100, height: 14)

                Spacer()

                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.creamDark.opacity(0.5))
                    .frame(width: 100, height: 14)
            }
        }
        .padding(20)
        .background(Color.accentGreen.opacity(0.9))
        .cornerRadius(16)
        .shimmer()
    }
}

#Preview {
    VStack(spacing: 16) {
        PortfolioSummarySkeleton()
        TickerCardSkeleton()
        TickerCardSkeleton()
    }
    .padding()
    .background(Color.creamWhite)
}
