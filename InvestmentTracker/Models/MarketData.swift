import Foundation

/// Live market data for a single asset.
struct MarketData: Identifiable, Codable {
    let ticker: String
    let price: Double
    let previousClose: Double
    let dailyChange: Double
    let dailyChangePercent: Double
    let weeklyChangePercent: Double
    let high: Double
    let low: Double
    let volume: Int64
    let marketCap: Double?
    let lastUpdated: Date

    var id: String { ticker }

    var isPositiveDay: Bool { dailyChange >= 0 }
    var trendEmoji: String { isPositiveDay ? "📈" : "📉" }

    /// Formatted display string matching the required output format.
    func formattedSummary(sentiment: Sentiment) -> String {
        let priceStr = String(format: "$%.2f", price)
        let dailyStr = String(format: "%+.2f%%", dailyChangePercent)
        let weeklyStr = String(format: "%+.2f%%", weeklyChangePercent)
        return "\(ticker): \(priceStr) (\(trendEmoji)) \(dailyStr) today | \(weeklyStr) week | Sentiment: \(sentiment.rawValue)"
    }
}

/// Historical price data point for charting.
struct PricePoint: Identifiable, Codable {
    let date: Date
    let open: Double
    let high: Double
    let low: Double
    let close: Double
    let volume: Int64

    var id: Date { date }
}

/// Technical indicators computed from price history.
struct TechnicalIndicators: Codable {
    let rsi14: Double?
    let sma20: Double?
    let sma50: Double?
    let sma200: Double?
    let ema12: Double?
    let ema26: Double?
    let macdLine: Double?
    let macdSignal: Double?
    let macdHistogram: Double?
    let bollingerUpper: Double?
    let bollingerLower: Double?
    let averageVolume: Int64?

    /// Derive a sentiment from RSI and moving averages.
    var derivedSentiment: Sentiment {
        guard let rsi = rsi14 else { return .neutral }
        if rsi > 70 { return .bearish }
        if rsi < 30 { return .bullish }

        if let sma20 = sma20, let sma50 = sma50 {
            if sma20 > sma50 { return .bullish }
            if sma20 < sma50 { return .bearish }
        }
        return .neutral
    }
}

/// News article for a given ticker.
struct NewsArticle: Identifiable, Codable {
    let id: String
    let headline: String
    let summary: String
    let source: String
    let url: String
    let publishedAt: Date
    let sentiment: Sentiment?
    let relatedTickers: [String]
}
