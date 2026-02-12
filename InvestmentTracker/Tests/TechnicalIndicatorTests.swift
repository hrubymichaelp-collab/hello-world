import XCTest
@testable import InvestmentTracker

final class TechnicalIndicatorTests: XCTestCase {

    // MARK: - RSI Tests

    func testRSICalculation_bullishTrend() {
        // Steadily increasing prices should give RSI > 50
        let prices = (0..<20).map { Double($0) * 2.0 + 100 }
        let rsi = calculateRSI(prices, period: 14)
        XCTAssertNotNil(rsi)
        XCTAssertGreaterThan(rsi!, 50)
    }

    func testRSICalculation_bearishTrend() {
        // Steadily decreasing prices should give RSI < 50
        let prices = (0..<20).map { 200 - Double($0) * 2.0 }
        let rsi = calculateRSI(prices, period: 14)
        XCTAssertNotNil(rsi)
        XCTAssertLessThan(rsi!, 50)
    }

    func testRSICalculation_insufficientData() {
        let prices = [100.0, 101.0, 102.0]
        let rsi = calculateRSI(prices, period: 14)
        XCTAssertNil(rsi)
    }

    // MARK: - SMA Tests

    func testSMACalculation() {
        let prices = [10.0, 20.0, 30.0, 40.0, 50.0]
        let sma = calculateSMA(prices, period: 5)
        XCTAssertNotNil(sma)
        XCTAssertEqual(sma!, 30.0, accuracy: 0.01)
    }

    func testSMACalculation_insufficientData() {
        let prices = [10.0, 20.0]
        let sma = calculateSMA(prices, period: 5)
        XCTAssertNil(sma)
    }

    // MARK: - EMA Tests

    func testEMACalculation() {
        let prices = (0..<30).map { Double($0) + 100 }
        let ema = calculateEMA(prices, period: 12)
        XCTAssertNotNil(ema)
        // EMA should be close to recent prices for trending data
        XCTAssertGreaterThan(ema!, 115)
    }

    // MARK: - Sentiment Derivation Tests

    func testSentimentDerivation_overbought() {
        let indicators = TechnicalIndicators(
            rsi14: 75, sma20: 100, sma50: 95, sma200: nil,
            ema12: nil, ema26: nil, macdLine: nil, macdSignal: nil,
            macdHistogram: nil, bollingerUpper: nil, bollingerLower: nil,
            averageVolume: nil
        )
        XCTAssertEqual(indicators.derivedSentiment, .bearish)
    }

    func testSentimentDerivation_oversold() {
        let indicators = TechnicalIndicators(
            rsi14: 25, sma20: 100, sma50: 95, sma200: nil,
            ema12: nil, ema26: nil, macdLine: nil, macdSignal: nil,
            macdHistogram: nil, bollingerUpper: nil, bollingerLower: nil,
            averageVolume: nil
        )
        XCTAssertEqual(indicators.derivedSentiment, .bullish)
    }

    func testSentimentDerivation_neutral() {
        let indicators = TechnicalIndicators(
            rsi14: 50, sma20: 100, sma50: 100, sma200: nil,
            ema12: nil, ema26: nil, macdLine: nil, macdSignal: nil,
            macdHistogram: nil, bollingerUpper: nil, bollingerLower: nil,
            averageVolume: nil
        )
        XCTAssertEqual(indicators.derivedSentiment, .neutral)
    }

    // MARK: - Market Data Tests

    func testMarketDataFormatting() {
        let data = MarketData(
            ticker: "NVDA", price: 875.50, previousClose: 860.00,
            dailyChange: 15.50, dailyChangePercent: 1.80,
            weeklyChangePercent: 5.23, high: 880.00, low: 855.00,
            volume: 45_000_000, marketCap: 2_100_000_000_000,
            lastUpdated: Date()
        )

        XCTAssertTrue(data.isPositiveDay)
        XCTAssertEqual(data.trendEmoji, "📈")

        let summary = data.formattedSummary(sentiment: .bullish)
        XCTAssertTrue(summary.contains("NVDA"))
        XCTAssertTrue(summary.contains("$875.50"))
        XCTAssertTrue(summary.contains("BULL"))
    }

    func testMarketDataNegativeDay() {
        let data = MarketData(
            ticker: "GOOGL", price: 175.20, previousClose: 177.50,
            dailyChange: -2.30, dailyChangePercent: -1.30,
            weeklyChangePercent: -0.85, high: 178.00, low: 174.50,
            volume: 22_000_000, marketCap: nil, lastUpdated: Date()
        )

        XCTAssertFalse(data.isPositiveDay)
        XCTAssertEqual(data.trendEmoji, "📉")
    }

    // MARK: - Portfolio Item Tests

    func testPortfolioItemFullSymbol() {
        let stock = PortfolioItem(ticker: "NVDA", displayName: "NVIDIA", assetType: .stock, exchange: "US")
        XCTAssertEqual(stock.fullSymbol, "NVDA.US")

        let crypto = PortfolioItem(ticker: "BTC", displayName: "Bitcoin", assetType: .crypto)
        XCTAssertEqual(crypto.fullSymbol, "BTC")
    }

    func testPortfolioItemTotalInvested() {
        let item = PortfolioItem(ticker: "NVDA", displayName: "NVIDIA", assetType: .stock, quantity: 10, avgBuyPrice: 500)
        XCTAssertEqual(item.totalInvested, 5000.0, accuracy: 0.01)
    }

    // MARK: - Investment Plan Tests

    func testDefaultInvestmentPlan() {
        let plan = InvestmentPlan.default
        XCTAssertEqual(plan.monthlyBudget, 230.0)
        XCTAssertEqual(plan.dcaFrequency, .weekly)
        XCTAssertEqual(plan.riskTolerance, .moderate)
    }

    func testDCAFrequencyInvestmentsPerMonth() {
        XCTAssertEqual(DCAFrequency.weekly.investmentsPerMonth, 4.33, accuracy: 0.01)
        XCTAssertEqual(DCAFrequency.biweekly.investmentsPerMonth, 2.17, accuracy: 0.01)
        XCTAssertEqual(DCAFrequency.monthly.investmentsPerMonth, 1.0, accuracy: 0.01)
    }

    func testRiskToleranceCryptoAllocation() {
        XCTAssertEqual(RiskTolerance.conservative.maxCryptoAllocation, 0.05)
        XCTAssertEqual(RiskTolerance.moderate.maxCryptoAllocation, 0.15)
        XCTAssertEqual(RiskTolerance.aggressive.maxCryptoAllocation, 0.30)
    }

    // MARK: - Helper Functions (mirroring TickerDetailViewModel calculations)

    private func calculateRSI(_ prices: [Double], period: Int) -> Double? {
        guard prices.count > period else { return nil }
        var gains: [Double] = []
        var losses: [Double] = []
        for i in 1..<prices.count {
            let change = prices[i] - prices[i - 1]
            gains.append(max(change, 0))
            losses.append(max(-change, 0))
        }
        let recentGains = Array(gains.suffix(period))
        let recentLosses = Array(losses.suffix(period))
        let avgGain = recentGains.reduce(0, +) / Double(period)
        let avgLoss = recentLosses.reduce(0, +) / Double(period)
        guard avgLoss > 0 else { return 100 }
        let rs = avgGain / avgLoss
        return 100 - (100 / (1 + rs))
    }

    private func calculateSMA(_ prices: [Double], period: Int) -> Double? {
        guard prices.count >= period else { return nil }
        let slice = prices.suffix(period)
        return slice.reduce(0, +) / Double(period)
    }

    private func calculateEMA(_ prices: [Double], period: Int) -> Double? {
        guard prices.count >= period else { return nil }
        let multiplier = 2.0 / Double(period + 1)
        var ema = prices.prefix(period).reduce(0, +) / Double(period)
        for i in period..<prices.count {
            ema = (prices[i] - ema) * multiplier + ema
        }
        return ema
    }
}
