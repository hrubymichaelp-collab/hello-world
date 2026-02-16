import SwiftUI

/// Hero card showing total portfolio value and daily P&L.
struct PortfolioSummaryCard: View {
    let totalValue: Double
    let dailyPnL: Double
    let dailyPnLPercent: Double
    let totalInvested: Double
    let totalGainLoss: Double

    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Portfolio Value")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.8))

            Text(formatCurrency(totalValue))
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .contentTransition(.numericText())

            Divider()
                .background(Color.white.opacity(0.3))

            HStack {
                // Daily P&L
                VStack(alignment: .leading, spacing: 4) {
                    Text("Today")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))

                    HStack(spacing: 4) {
                        Image(systemName: dailyPnL >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.caption2)

                        Text(formatCurrency(dailyPnL))
                            .font(.system(.subheadline, design: .monospaced, weight: .semibold))

                        Text("(\(String(format: "%+.2f%%", dailyPnLPercent)))")
                            .font(.caption)
                    }
                    .foregroundColor(dailyPnL >= 0 ? .green.opacity(0.9) : .red.opacity(0.9))
                }

                Spacer()

                // Total Gain/Loss
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Total P&L")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.7))

                    Text(formatCurrency(totalGainLoss))
                        .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                        .foregroundColor(totalGainLoss >= 0 ? .green.opacity(0.9) : .red.opacity(0.9))
                }
            }

            // Invested amount
            HStack {
                Text("Invested: \(formatCurrency(totalInvested))")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))

                Spacer()

                if totalInvested > 0 {
                    let returnPct = (totalGainLoss / totalInvested) * 100
                    Text("\(String(format: "%+.1f%%", returnPct)) return")
                        .font(.caption)
                        .foregroundColor(totalGainLoss >= 0 ? .green.opacity(0.8) : .red.opacity(0.8))
                }
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    Color.accentGreen,
                    Color.accentGreen.opacity(0.85),
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(16)
        .shadow(color: Color.accentGreen.opacity(0.3), radius: 12, y: 4)
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "$"
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }
}

#Preview {
    PortfolioSummaryCard(
        totalValue: 15_432.50,
        dailyPnL: 234.80,
        dailyPnLPercent: 1.55,
        totalInvested: 12_000,
        totalGainLoss: 3_432.50
    )
    .padding()
    .background(Color.creamWhite)
}
