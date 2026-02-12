import SwiftUI
import Charts

/// Detailed view for a single ticker with charts, indicators, and news.
struct TickerDetailView: View {
    @StateObject private var viewModel: TickerDetailViewModel
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss

    init(item: PortfolioItem) {
        _viewModel = StateObject(wrappedValue: TickerDetailViewModel(item: item))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Price Header
                priceHeader

                // Chart
                chartSection

                // Technical Indicators
                if let indicators = viewModel.technicalIndicators {
                    technicalIndicatorsSection(indicators)
                }

                // Sentiment
                sentimentSection

                // Holdings
                holdingsSection

                // News
                newsSection
            }
            .padding()
        }
        .background(Color.adaptiveBackground(colorScheme))
        .navigationTitle(viewModel.item.fullSymbol)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") { dismiss() }
            }
        }
        .task {
            await viewModel.loadData()
        }
    }

    // MARK: - Price Header

    private var priceHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(viewModel.item.displayName)
                .font(.headline)
                .foregroundColor(.textSecondary)

            if let data = viewModel.currentMarketData {
                HStack(alignment: .firstTextBaseline) {
                    Text(formatPrice(data.price))
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundColor(Color.adaptiveText(colorScheme))
                        .contentTransition(.numericText())

                    VStack(alignment: .leading) {
                        HStack(spacing: 4) {
                            Text(data.trendEmoji)
                            Text(String(format: "%+.2f%%", data.dailyChangePercent))
                                .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                                .foregroundColor(Color.priceChange(data.dailyChange))
                        }

                        if data.weeklyChangePercent != 0 {
                            Text("Week: \(String(format: "%+.2f%%", data.weeklyChangePercent))")
                                .font(.caption)
                                .foregroundColor(Color.priceChange(data.weeklyChangePercent))
                        }
                    }
                }

                HStack(spacing: 16) {
                    Label("H: \(formatPrice(data.high))", systemImage: "arrow.up")
                    Label("L: \(formatPrice(data.low))", systemImage: "arrow.down")
                    if data.volume > 0 {
                        Label("Vol: \(formatVolume(data.volume))", systemImage: "chart.bar")
                    }
                }
                .font(.caption)
                .foregroundColor(.textSecondary)
            } else {
                Text("Loading...")
                    .font(.title)
                    .foregroundColor(.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    // MARK: - Chart

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Time Range Picker
            Picker("Time Range", selection: Binding(
                get: { viewModel.selectedTimeRange },
                set: { range in Task { await viewModel.changeTimeRange(range) } }
            )) {
                ForEach(TickerDetailViewModel.TimeRange.allCases) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)

            if viewModel.isLoadingChart {
                ProgressView()
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
            } else if viewModel.priceHistory.isEmpty {
                Text("No chart data available")
                    .foregroundColor(.textSecondary)
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
            } else {
                Chart(viewModel.priceHistory) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Price", point.close)
                    )
                    .foregroundStyle(
                        chartGradient
                    )
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Price", point.close)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentGreen.opacity(0.2), Color.accentGreen.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: stride)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
                .frame(height: 200)
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    private var stride: Int {
        switch viewModel.selectedTimeRange {
        case .oneWeek: return 1
        case .oneMonth: return 7
        case .threeMonths: return 14
        case .sixMonths: return 30
        case .oneYear: return 60
        }
    }

    private var chartGradient: LinearGradient {
        LinearGradient(
            colors: [.accentGreen, .accentGreenLight],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    // MARK: - Technical Indicators

    private func technicalIndicatorsSection(_ indicators: TechnicalIndicators) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Technical Indicators")
                .font(.headline)
                .foregroundColor(Color.adaptiveText(colorScheme))

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
            ], spacing: 10) {
                if let rsi = indicators.rsi14 {
                    IndicatorTile(
                        name: "RSI (14)",
                        value: String(format: "%.1f", rsi),
                        status: rsi > 70 ? "Overbought" : rsi < 30 ? "Oversold" : "Neutral",
                        color: rsi > 70 ? .accentRed : rsi < 30 ? .accentGreen : .accentOrange
                    )
                }

                if let sma20 = indicators.sma20 {
                    IndicatorTile(
                        name: "SMA 20",
                        value: formatPrice(sma20),
                        status: (viewModel.currentMarketData?.price ?? 0) > sma20 ? "Above" : "Below",
                        color: (viewModel.currentMarketData?.price ?? 0) > sma20 ? .accentGreen : .accentRed
                    )
                }

                if let sma50 = indicators.sma50 {
                    IndicatorTile(
                        name: "SMA 50",
                        value: formatPrice(sma50),
                        status: (viewModel.currentMarketData?.price ?? 0) > sma50 ? "Above" : "Below",
                        color: (viewModel.currentMarketData?.price ?? 0) > sma50 ? .accentGreen : .accentRed
                    )
                }

                if let macd = indicators.macdLine {
                    IndicatorTile(
                        name: "MACD",
                        value: String(format: "%.2f", macd),
                        status: macd > 0 ? "Bullish" : "Bearish",
                        color: macd > 0 ? .accentGreen : .accentRed
                    )
                }
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    // MARK: - Sentiment

    private var sentimentSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Sentiment")
                    .font(.headline)
                    .foregroundColor(Color.adaptiveText(colorScheme))

                HStack(spacing: 8) {
                    Text(viewModel.sentiment.emoji)
                        .font(.title2)

                    Text(viewModel.sentiment.rawValue)
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundColor(sentimentColor)
                }
            }

            Spacer()

            // Sentiment gauge
            ZStack {
                Circle()
                    .stroke(Color.creamDark, lineWidth: 4)
                    .frame(width: 50, height: 50)

                Circle()
                    .trim(from: 0, to: sentimentFill)
                    .stroke(sentimentColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: viewModel.sentiment)
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    private var sentimentColor: Color {
        switch viewModel.sentiment {
        case .bullish: return .accentGreen
        case .bearish: return .accentRed
        case .neutral: return .accentOrange
        }
    }

    private var sentimentFill: Double {
        switch viewModel.sentiment {
        case .bullish: return 0.8
        case .bearish: return 0.3
        case .neutral: return 0.5
        }
    }

    // MARK: - Holdings

    private var holdingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your Holdings")
                .font(.headline)
                .foregroundColor(Color.adaptiveText(colorScheme))

            if viewModel.item.quantity > 0 {
                let currentPrice = viewModel.currentMarketData?.price ?? viewModel.item.avgBuyPrice
                let currentValue = viewModel.item.quantity * currentPrice
                let gainLoss = currentValue - viewModel.item.totalInvested
                let gainLossPct = viewModel.item.totalInvested > 0
                    ? (gainLoss / viewModel.item.totalInvested) * 100 : 0

                HStack {
                    VStack(alignment: .leading) {
                        Text("Quantity")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text(String(format: "%.4f", viewModel.item.quantity))
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    Spacer()
                    VStack(alignment: .center) {
                        Text("Avg Cost")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text(formatPrice(viewModel.item.avgBuyPrice))
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("P&L")
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                        Text("\(formatPrice(gainLoss)) (\(String(format: "%+.1f%%", gainLossPct)))")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(Color.priceChange(gainLoss))
                    }
                }
            } else {
                Text("No holdings yet. Start investing!")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    // MARK: - News

    private var newsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Latest News")
                .font(.headline)
                .foregroundColor(Color.adaptiveText(colorScheme))

            if viewModel.isLoadingNews {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if viewModel.newsArticles.isEmpty {
                Text("No recent news available")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)
                    .padding()
            } else {
                ForEach(viewModel.newsArticles.prefix(5)) { article in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(article.headline)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(Color.adaptiveText(colorScheme))
                            .lineLimit(2)

                        HStack {
                            Text(article.source)
                                .font(.caption2)
                                .foregroundColor(.textSecondary)

                            Spacer()

                            Text(article.publishedAt, style: .relative)
                                .font(.caption2)
                                .foregroundColor(.textSecondary)
                        }
                    }
                    .padding(.vertical, 4)

                    if article.id != viewModel.newsArticles.prefix(5).last?.id {
                        Divider()
                    }
                }
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    // MARK: - Formatters

    private func formatPrice(_ price: Double) -> String {
        if price >= 1000 {
            return String(format: "$%.0f", price)
        } else if price >= 1 {
            return String(format: "$%.2f", price)
        } else {
            return String(format: "$%.4f", price)
        }
    }

    private func formatVolume(_ volume: Int64) -> String {
        if volume >= 1_000_000_000 {
            return String(format: "%.1fB", Double(volume) / 1_000_000_000)
        } else if volume >= 1_000_000 {
            return String(format: "%.1fM", Double(volume) / 1_000_000)
        } else if volume >= 1_000 {
            return String(format: "%.1fK", Double(volume) / 1_000)
        }
        return "\(volume)"
    }
}

// MARK: - Indicator Tile

struct IndicatorTile: View {
    let name: String
    let value: String
    let status: String
    let color: Color
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.caption)
                .foregroundColor(.textSecondary)

            Text(value)
                .font(.system(.subheadline, design: .monospaced, weight: .semibold))
                .foregroundColor(Color.adaptiveText(colorScheme))

            Text(status)
                .font(.caption2)
                .fontWeight(.medium)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(color.opacity(0.06))
        .cornerRadius(8)
    }
}
