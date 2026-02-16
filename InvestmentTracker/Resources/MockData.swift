import Foundation

/// Mock data for SwiftUI previews and testing.
enum MockData {
    // MARK: - Portfolio Items

    static let portfolioItems: [PortfolioItem] = [
        PortfolioItem(ticker: "NVDA", displayName: "NVIDIA Corp.", assetType: .stock, exchange: "US", quantity: 5.5, avgBuyPrice: 450, targetAllocation: 0.12),
        PortfolioItem(ticker: "GOOGL", displayName: "Alphabet Inc.", assetType: .stock, exchange: "US", quantity: 3.0, avgBuyPrice: 140, targetAllocation: 0.10),
        PortfolioItem(ticker: "BTC", displayName: "Bitcoin", assetType: .crypto, quantity: 0.015, avgBuyPrice: 42000, targetAllocation: 0.08),
        PortfolioItem(ticker: "SPY5", displayName: "S&P 500 ETF", assetType: .etf, exchange: "UK", quantity: 10, avgBuyPrice: 45, targetAllocation: 0.15),
        PortfolioItem(ticker: "AMZN", displayName: "Amazon.com", assetType: .stock, exchange: "US", quantity: 2.0, avgBuyPrice: 175, targetAllocation: 0.10),
        PortfolioItem(ticker: "ETH", displayName: "Ethereum", assetType: .crypto, quantity: 0.5, avgBuyPrice: 2200, targetAllocation: 0.05),
        PortfolioItem(ticker: "META", displayName: "Meta Platforms", assetType: .stock, exchange: "US", quantity: 4.0, avgBuyPrice: 350, targetAllocation: 0.08),
        PortfolioItem(ticker: "ADBE", displayName: "Adobe Inc.", assetType: .stock, exchange: "US", quantity: 0, avgBuyPrice: 0, targetAllocation: 0.06),
    ]

    // MARK: - Market Data

    static let marketDataMap: [String: MarketData] = [
        "NVDA": MarketData(ticker: "NVDA", price: 875.50, previousClose: 860.00, dailyChange: 15.50, dailyChangePercent: 1.80, weeklyChangePercent: 5.23, high: 880.00, low: 855.00, volume: 45_000_000, marketCap: 2_100_000_000_000, lastUpdated: Date()),
        "GOOGL": MarketData(ticker: "GOOGL", price: 175.20, previousClose: 177.50, dailyChange: -2.30, dailyChangePercent: -1.30, weeklyChangePercent: -0.85, high: 178.00, low: 174.50, volume: 22_000_000, marketCap: 2_200_000_000_000, lastUpdated: Date()),
        "BTC": MarketData(ticker: "BTC", price: 97_500.00, previousClose: 95_800.00, dailyChange: 1700.00, dailyChangePercent: 1.77, weeklyChangePercent: 8.50, high: 98_200.00, low: 95_000.00, volume: 35_000_000_000, marketCap: 1_900_000_000_000, lastUpdated: Date()),
        "SPY5": MarketData(ticker: "SPY5", price: 52.30, previousClose: 51.80, dailyChange: 0.50, dailyChangePercent: 0.97, weeklyChangePercent: 1.20, high: 52.50, low: 51.50, volume: 1_500_000, marketCap: nil, lastUpdated: Date()),
        "AMZN": MarketData(ticker: "AMZN", price: 225.40, previousClose: 222.10, dailyChange: 3.30, dailyChangePercent: 1.49, weeklyChangePercent: 3.10, high: 226.00, low: 221.50, volume: 30_000_000, marketCap: 2_350_000_000_000, lastUpdated: Date()),
        "ETH": MarketData(ticker: "ETH", price: 3_850.00, previousClose: 3_780.00, dailyChange: 70.00, dailyChangePercent: 1.85, weeklyChangePercent: 6.20, high: 3_900.00, low: 3_750.00, volume: 15_000_000_000, marketCap: 465_000_000_000, lastUpdated: Date()),
        "META": MarketData(ticker: "META", price: 585.60, previousClose: 590.20, dailyChange: -4.60, dailyChangePercent: -0.78, weeklyChangePercent: 2.35, high: 592.00, low: 583.00, volume: 18_000_000, marketCap: 1_500_000_000_000, lastUpdated: Date()),
        "ADBE": MarketData(ticker: "ADBE", price: 485.30, previousClose: 480.00, dailyChange: 5.30, dailyChangePercent: 1.10, weeklyChangePercent: -2.10, high: 488.00, low: 478.00, volume: 3_500_000, marketCap: 218_000_000_000, lastUpdated: Date()),
    ]

    // MARK: - Price History (30 days sample for NVDA)

    static let samplePriceHistory: [PricePoint] = {
        let calendar = Calendar.current
        let baseDate = Date()
        var points: [PricePoint] = []
        var price = 820.0

        for i in (0..<30).reversed() {
            guard let date = calendar.date(byAdding: .day, value: -i, to: baseDate) else { continue }
            let dailyChange = Double.random(in: -15...20)
            price += dailyChange
            let high = price + Double.random(in: 5...15)
            let low = price - Double.random(in: 5...15)

            points.append(PricePoint(
                date: date,
                open: price - dailyChange / 2,
                high: high,
                low: low,
                close: price,
                volume: Int64.random(in: 30_000_000...60_000_000)
            ))
        }
        return points
    }()

    // MARK: - Technical Indicators

    static let sampleIndicators = TechnicalIndicators(
        rsi14: 58.3,
        sma20: 855.40,
        sma50: 810.20,
        sma200: 680.50,
        ema12: 862.10,
        ema26: 840.30,
        macdLine: 21.80,
        macdSignal: 18.50,
        macdHistogram: 3.30,
        bollingerUpper: 905.60,
        bollingerLower: 805.20,
        averageVolume: 42_500_000
    )

    // MARK: - News

    static let sampleNews: [NewsArticle] = [
        NewsArticle(id: "1", headline: "NVIDIA Reports Record Q4 Revenue Driven by AI Demand", summary: "NVIDIA's data center revenue surged as AI infrastructure spending accelerated across major cloud providers.", source: "Reuters", url: "https://example.com", publishedAt: Date().addingTimeInterval(-3600), sentiment: .bullish, relatedTickers: ["NVDA"]),
        NewsArticle(id: "2", headline: "Tech Sector Rally Extends Into Second Week", summary: "Major technology stocks continue to climb as investors remain optimistic about AI growth and corporate earnings.", source: "Bloomberg", url: "https://example.com", publishedAt: Date().addingTimeInterval(-7200), sentiment: .bullish, relatedTickers: ["NVDA", "GOOGL", "META"]),
        NewsArticle(id: "3", headline: "Federal Reserve Signals Cautious Approach to Rate Cuts", summary: "Fed officials indicated they need more confidence that inflation is sustainably declining before cutting rates.", source: "CNBC", url: "https://example.com", publishedAt: Date().addingTimeInterval(-14400), sentiment: .neutral, relatedTickers: []),
    ]

    // MARK: - Recommendations

    static let sampleRecommendations: [InvestmentRecommendation] = [
        InvestmentRecommendation(ticker: "GOOGL", displayName: "Alphabet Inc.", suggestedAmount: 75, rationale: "down 1.3% today creating a dip-buy opportunity; 0.85% weekly pullback suggests undervaluation", sentiment: .neutral, confidenceScore: 0.82, isTopPick: true),
        InvestmentRecommendation(ticker: "NVDA", displayName: "NVIDIA Corp.", suggestedAmount: 50, rationale: "strong 5.2% weekly momentum; solid AI tailwinds continuing", sentiment: .bullish, confidenceScore: 0.75, isTopPick: false),
        InvestmentRecommendation(ticker: "ADBE", displayName: "Adobe Inc.", suggestedAmount: 40, rationale: "initiating a position for diversification; 2.1% weekly pullback", sentiment: .neutral, confidenceScore: 0.68, isTopPick: false),
    ]
}
