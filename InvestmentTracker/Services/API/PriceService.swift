import Foundation
import Combine

/// Unified price service that routes requests to the correct API,
/// handles caching (15-minute TTL), rate limiting, and fallback logic.
@MainActor
final class PriceService: ObservableObject {
    static let shared = PriceService()

    @Published var marketDataCache: [String: MarketData] = [:]
    @Published var isLoading = false
    @Published var lastError: APIError?

    private let alphaVantage: AlphaVantageService
    private let coinGecko: CoinGeckoService
    private let finnhub: FinnhubService

    private var cacheTimestamps: [String: Date] = [:]
    private var alphaVantageCallsToday: Int = 0
    private var lastResetDate: Date = .distantPast

    private let cacheTTL: TimeInterval = 15 * 60 // 15 minutes
    private let maxAlphaVantageCallsPerDay = 25

    init(
        alphaVantage: AlphaVantageService = AlphaVantageService(),
        coinGecko: CoinGeckoService = CoinGeckoService(),
        finnhub: FinnhubService = FinnhubService()
    ) {
        self.alphaVantage = alphaVantage
        self.coinGecko = coinGecko
        self.finnhub = finnhub
    }

    // MARK: - Public API

    /// Fetch live quote for a single ticker.
    func fetchQuote(for ticker: String, assetType: AssetType) async throws -> MarketData {
        // Check cache first
        if let cached = getCachedData(for: ticker) {
            return cached
        }

        let data: MarketData
        switch assetType {
        case .crypto:
            data = try await coinGecko.fetchQuote(for: ticker)
        case .stock, .etf:
            data = try await fetchStockQuoteWithFallback(ticker)
        }

        cacheData(data, for: ticker)
        return data
    }

    /// Fetch quotes for all portfolio items.
    func fetchAllQuotes(for items: [PortfolioItem]) async {
        isLoading = true
        lastError = nil

        // Separate crypto from stocks/ETFs for batch handling
        let cryptoItems = items.filter { $0.assetType == .crypto }
        let stockItems = items.filter { $0.assetType != .crypto }

        // Fetch crypto in batch
        if !cryptoItems.isEmpty {
            do {
                let symbols = cryptoItems.map { $0.ticker }
                let results = try await coinGecko.fetchBatchQuotes(for: symbols)
                for data in results {
                    cacheData(data, for: data.ticker)
                }
            } catch {
                lastError = error as? APIError ?? .networkError(error)
            }
        }

        // Fetch stocks/ETFs individually (rate-limited)
        for item in stockItems {
            if getCachedData(for: item.ticker) != nil { continue }

            do {
                let data = try await fetchStockQuoteWithFallback(item.fullSymbol)
                cacheData(data, for: item.ticker)
            } catch {
                lastError = error as? APIError ?? .networkError(error)
            }

            // Small delay to avoid rate limiting
            try? await Task.sleep(nanoseconds: 200_000_000) // 200ms
        }

        isLoading = false
    }

    /// Fetch historical prices for charting.
    func fetchHistory(for ticker: String, assetType: AssetType, days: Int = 30) async throws -> [PricePoint] {
        switch assetType {
        case .crypto:
            return try await coinGecko.fetchDailyHistory(for: ticker, days: days)
        case .stock, .etf:
            if canCallAlphaVantage() {
                do {
                    incrementAlphaVantageCounter()
                    return try await alphaVantage.fetchDailyHistory(for: ticker, days: days)
                } catch {
                    return try await finnhub.fetchDailyHistory(for: ticker, days: days)
                }
            } else {
                return try await finnhub.fetchDailyHistory(for: ticker, days: days)
            }
        }
    }

    /// Fetch news for a ticker.
    func fetchNews(for ticker: String) async throws -> [NewsArticle] {
        try await finnhub.fetchNews(for: ticker)
    }

    /// Clear all cached data.
    func clearCache() {
        marketDataCache.removeAll()
        cacheTimestamps.removeAll()
    }

    // MARK: - Computed Properties

    /// Total portfolio value based on cached market data.
    func totalPortfolioValue(for items: [PortfolioItem]) -> Double {
        items.reduce(0) { total, item in
            let price = marketDataCache[item.ticker]?.price ?? item.avgBuyPrice
            return total + (item.quantity * price)
        }
    }

    /// Total daily P&L.
    func totalDailyPnL(for items: [PortfolioItem]) -> Double {
        items.reduce(0) { total, item in
            guard let data = marketDataCache[item.ticker] else { return total }
            return total + (data.dailyChange * item.quantity)
        }
    }

    // MARK: - Private

    private func getCachedData(for ticker: String) -> MarketData? {
        guard let timestamp = cacheTimestamps[ticker],
              Date().timeIntervalSince(timestamp) < cacheTTL,
              let data = marketDataCache[ticker] else {
            return nil
        }
        return data
    }

    private func cacheData(_ data: MarketData, for ticker: String) {
        marketDataCache[ticker] = data
        cacheTimestamps[ticker] = Date()
    }

    private func fetchStockQuoteWithFallback(_ symbol: String) async throws -> MarketData {
        if canCallAlphaVantage() {
            do {
                incrementAlphaVantageCounter()
                return try await alphaVantage.fetchQuote(for: symbol)
            } catch {
                // Fall back to Finnhub
                return try await finnhub.fetchQuote(for: symbol)
            }
        } else {
            return try await finnhub.fetchQuote(for: symbol)
        }
    }

    private func canCallAlphaVantage() -> Bool {
        resetDailyCounterIfNeeded()
        return alphaVantageCallsToday < maxAlphaVantageCallsPerDay
    }

    private func incrementAlphaVantageCounter() {
        resetDailyCounterIfNeeded()
        alphaVantageCallsToday += 1
    }

    private func resetDailyCounterIfNeeded() {
        if !Calendar.current.isDateInToday(lastResetDate) {
            alphaVantageCallsToday = 0
            lastResetDate = Date()
        }
    }
}
