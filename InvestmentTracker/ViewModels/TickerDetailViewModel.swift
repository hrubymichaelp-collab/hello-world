import Foundation
import Combine

/// ViewModel for the ticker detail view with charts, indicators, and news.
@MainActor
final class TickerDetailViewModel: ObservableObject {
    @Published var priceHistory: [PricePoint] = []
    @Published var technicalIndicators: TechnicalIndicators?
    @Published var newsArticles: [NewsArticle] = []
    @Published var sentiment: Sentiment = .neutral
    @Published var isLoadingChart = false
    @Published var isLoadingNews = false
    @Published var errorMessage: String?
    @Published var selectedTimeRange: TimeRange = .oneMonth

    let item: PortfolioItem
    private let priceService: PriceService

    var currentMarketData: MarketData? {
        priceService.marketDataCache[item.ticker]
    }

    init(item: PortfolioItem, priceService: PriceService = .shared) {
        self.item = item
        self.priceService = priceService
    }

    enum TimeRange: String, CaseIterable, Identifiable {
        case oneWeek = "1W"
        case oneMonth = "1M"
        case threeMonths = "3M"
        case sixMonths = "6M"
        case oneYear = "1Y"

        var id: String { rawValue }

        var days: Int {
            switch self {
            case .oneWeek: return 7
            case .oneMonth: return 30
            case .threeMonths: return 90
            case .sixMonths: return 180
            case .oneYear: return 365
            }
        }
    }

    func loadData() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.loadPriceHistory() }
            group.addTask { await self.loadNews() }
        }
    }

    func loadPriceHistory() async {
        isLoadingChart = true
        defer { isLoadingChart = false }

        do {
            priceHistory = try await priceService.fetchHistory(
                for: item.fullSymbol,
                assetType: item.assetType,
                days: selectedTimeRange.days
            )
            technicalIndicators = calculateIndicators(from: priceHistory)
            sentiment = technicalIndicators?.derivedSentiment ?? .neutral
        } catch {
            errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
        }
    }

    func loadNews() async {
        isLoadingNews = true
        defer { isLoadingNews = false }

        do {
            newsArticles = try await priceService.fetchNews(for: item.fullSymbol)
        } catch {
            // News is non-critical, don't show error
        }
    }

    func changeTimeRange(_ range: TimeRange) async {
        selectedTimeRange = range
        await loadPriceHistory()
    }

    // MARK: - Technical Indicators Calculation

    private func calculateIndicators(from prices: [PricePoint]) -> TechnicalIndicators {
        let closes = prices.map { $0.close }
        let volumes = prices.map { $0.volume }

        return TechnicalIndicators(
            rsi14: calculateRSI(closes, period: 14),
            sma20: calculateSMA(closes, period: 20),
            sma50: calculateSMA(closes, period: 50),
            sma200: calculateSMA(closes, period: 200),
            ema12: calculateEMA(closes, period: 12),
            ema26: calculateEMA(closes, period: 26),
            macdLine: calculateMACD(closes).line,
            macdSignal: calculateMACD(closes).signal,
            macdHistogram: calculateMACD(closes).histogram,
            bollingerUpper: calculateBollinger(closes).upper,
            bollingerLower: calculateBollinger(closes).lower,
            averageVolume: volumes.isEmpty ? nil : Int64(volumes.map { Double($0) }.reduce(0, +) / Double(volumes.count))
        )
    }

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

    private func calculateMACD(_ prices: [Double]) -> (line: Double?, signal: Double?, histogram: Double?) {
        guard let ema12 = calculateEMA(prices, period: 12),
              let ema26 = calculateEMA(prices, period: 26) else {
            return (nil, nil, nil)
        }
        let macdLine = ema12 - ema26
        // Signal line would need full MACD history; simplified here
        return (macdLine, nil, nil)
    }

    private func calculateBollinger(_ prices: [Double]) -> (upper: Double?, lower: Double?) {
        guard let sma = calculateSMA(prices, period: 20), prices.count >= 20 else {
            return (nil, nil)
        }
        let recentPrices = Array(prices.suffix(20))
        let variance = recentPrices.reduce(0) { $0 + pow($1 - sma, 2) } / 20
        let stdDev = sqrt(variance)
        return (sma + 2 * stdDev, sma - 2 * stdDev)
    }
}
