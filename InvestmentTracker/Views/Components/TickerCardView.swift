import SwiftUI

/// Compact card view for displaying a single ticker in the grid.
struct TickerCardView: View {
    let item: PortfolioItem
    let marketData: MarketData?
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header: Ticker + Asset Type Badge
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.fullSymbol)
                        .font(.system(.headline, design: .monospaced, weight: .bold))
                        .foregroundColor(Color.adaptiveText(colorScheme))

                    Text(item.displayName)
                        .font(.caption)
                        .foregroundColor(.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: item.assetType.iconName)
                    .font(.caption)
                    .foregroundColor(.accentGreen)
                    .padding(4)
                    .background(Color.accentGreen.opacity(0.1))
                    .cornerRadius(4)
            }

            Divider()

            // Price
            if let data = marketData {
                Text(formatPrice(data.price))
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundColor(Color.adaptiveText(colorScheme))
                    .contentTransition(.numericText())

                // Daily Change
                HStack(spacing: 4) {
                    Text(data.trendEmoji)
                        .font(.caption)

                    Text(String(format: "%+.2f%%", data.dailyChangePercent))
                        .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                        .foregroundColor(Color.priceChange(data.dailyChange))
                }

                // Weekly Change
                if data.weeklyChangePercent != 0 {
                    Text("Week: \(String(format: "%+.2f%%", data.weeklyChangePercent))")
                        .font(.caption2)
                        .foregroundColor(Color.priceChange(data.weeklyChangePercent))
                }
            } else {
                Text("--")
                    .font(.title2)
                    .foregroundColor(.textSecondary)
            }

            // Holdings
            if item.quantity > 0 {
                Divider()
                HStack {
                    Text("\(String(format: "%.4f", item.quantity)) shares")
                        .font(.caption2)
                        .foregroundColor(.textSecondary)

                    Spacer()

                    if let price = marketData?.price {
                        Text(formatPrice(item.quantity * price))
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(Color.adaptiveText(colorScheme))
                    }
                }
            }
        }
        .padding(12)
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.3 : 0.06), radius: 8, y: 2)
    }

    private func formatPrice(_ price: Double) -> String {
        if price >= 1000 {
            return String(format: "$%.0f", price)
        } else if price >= 1 {
            return String(format: "$%.2f", price)
        } else {
            return String(format: "$%.4f", price)
        }
    }
}

#Preview {
    let item = PortfolioItem(
        ticker: "NVDA",
        displayName: "NVIDIA Corp.",
        assetType: .stock,
        exchange: "US",
        quantity: 5.5,
        avgBuyPrice: 450
    )

    let data = MarketData(
        ticker: "NVDA",
        price: 875.50,
        previousClose: 860.00,
        dailyChange: 15.50,
        dailyChangePercent: 1.80,
        weeklyChangePercent: 5.23,
        high: 880.00,
        low: 855.00,
        volume: 45_000_000,
        marketCap: 2_100_000_000_000,
        lastUpdated: Date()
    )

    TickerCardView(item: item, marketData: data)
        .frame(width: 180)
        .padding()
        .background(Color.creamWhite)
}
