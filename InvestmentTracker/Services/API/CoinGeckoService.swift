import Foundation

/// Service for fetching cryptocurrency data from CoinGecko API.
/// Free tier: unlimited requests (with reasonable rate limiting).
final class CoinGeckoService: APIServiceProtocol {
    private let baseURL = "https://api.coingecko.com/api/v3"
    private let session: URLSession

    /// Maps our ticker symbols to CoinGecko IDs.
    private static let symbolToID: [String: String] = [
        "BTC": "bitcoin",
        "ETH": "ethereum",
        "SOL": "solana",
        "ADA": "cardano",
        "DOT": "polkadot",
        "AVAX": "avalanche-2",
        "MATIC": "matic-network",
        "LINK": "chainlink",
        "XRP": "ripple",
        "DOGE": "dogecoin",
    ]

    init(session: URLSession = .apiSession) {
        self.session = session
    }

    // MARK: - Quote

    func fetchQuote(for symbol: String) async throws -> MarketData {
        guard let coinID = Self.symbolToID[symbol.uppercased()] else {
            throw APIError.unknown("Unknown cryptocurrency: \(symbol)")
        }

        guard var components = URLComponents(string: "\(baseURL)/coins/markets") else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "vs_currency", value: "usd"),
            URLQueryItem(name: "ids", value: coinID),
            URLQueryItem(name: "order", value: "market_cap_desc"),
            URLQueryItem(name: "sparkline", value: "false"),
            URLQueryItem(name: "price_change_percentage", value: "24h,7d"),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let coins = try JSONDecoder().decode([CoinGeckoMarketCoin].self, from: data)
        guard let coin = coins.first else {
            throw APIError.noData
        }
        return coin.toMarketData(ticker: symbol.uppercased())
    }

    // MARK: - Batch Quotes

    func fetchBatchQuotes(for symbols: [String]) async throws -> [MarketData] {
        let ids = symbols.compactMap { Self.symbolToID[$0.uppercased()] }
        guard !ids.isEmpty else { return [] }

        guard var components = URLComponents(string: "\(baseURL)/coins/markets") else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "vs_currency", value: "usd"),
            URLQueryItem(name: "ids", value: ids.joined(separator: ",")),
            URLQueryItem(name: "order", value: "market_cap_desc"),
            URLQueryItem(name: "sparkline", value: "false"),
            URLQueryItem(name: "price_change_percentage", value: "24h,7d"),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let coins = try JSONDecoder().decode([CoinGeckoMarketCoin].self, from: data)

        let idToSymbol = Dictionary(uniqueKeysWithValues: symbols.compactMap { symbol -> (String, String)? in
            guard let id = Self.symbolToID[symbol.uppercased()] else { return nil }
            return (id, symbol.uppercased())
        })

        return coins.compactMap { coin in
            guard let ticker = idToSymbol[coin.id] else { return nil }
            return coin.toMarketData(ticker: ticker)
        }
    }

    // MARK: - Daily History

    func fetchDailyHistory(for symbol: String, days: Int) async throws -> [PricePoint] {
        guard let coinID = Self.symbolToID[symbol.uppercased()] else {
            throw APIError.unknown("Unknown cryptocurrency: \(symbol)")
        }

        guard var components = URLComponents(string: "\(baseURL)/coins/\(coinID)/market_chart") else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "vs_currency", value: "usd"),
            URLQueryItem(name: "days", value: "\(days)"),
            URLQueryItem(name: "interval", value: "daily"),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let chart = try JSONDecoder().decode(CoinGeckoChartResponse.self, from: data)

        return chart.prices.map { pair in
            let timestamp = pair[0] / 1000 // CoinGecko uses milliseconds
            let price = pair[1]
            return PricePoint(
                date: Date(timeIntervalSince1970: timestamp),
                open: price,
                high: price,
                low: price,
                close: price,
                volume: 0
            )
        }
    }

    // MARK: - Helpers

    private func validateResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else { return }
        switch httpResponse.statusCode {
        case 200...299: return
        case 429: throw APIError.rateLimitExceeded
        default: throw APIError.httpError(statusCode: httpResponse.statusCode)
        }
    }
}

// MARK: - Response Models

private struct CoinGeckoMarketCoin: Decodable {
    let id: String
    let symbol: String
    let name: String
    let currentPrice: Double?
    let marketCap: Double?
    let totalVolume: Double?
    let high24h: Double?
    let low24h: Double?
    let priceChange24h: Double?
    let priceChangePercentage24h: Double?
    let priceChangePercentage7dInCurrency: Double?

    enum CodingKeys: String, CodingKey {
        case id, symbol, name
        case currentPrice = "current_price"
        case marketCap = "market_cap"
        case totalVolume = "total_volume"
        case high24h = "high_24h"
        case low24h = "low_24h"
        case priceChange24h = "price_change_24h"
        case priceChangePercentage24h = "price_change_percentage_24h"
        case priceChangePercentage7dInCurrency = "price_change_percentage_7d_in_currency"
    }

    func toMarketData(ticker: String) -> MarketData {
        let price = currentPrice ?? 0
        let change24h = priceChange24h ?? 0
        return MarketData(
            ticker: ticker,
            price: price,
            previousClose: price - change24h,
            dailyChange: change24h,
            dailyChangePercent: priceChangePercentage24h ?? 0,
            weeklyChangePercent: priceChangePercentage7dInCurrency ?? 0,
            high: high24h ?? price,
            low: low24h ?? price,
            volume: Int64(totalVolume ?? 0),
            marketCap: marketCap,
            lastUpdated: Date()
        )
    }
}

private struct CoinGeckoChartResponse: Decodable {
    let prices: [[Double]]
    let marketCaps: [[Double]]
    let totalVolumes: [[Double]]

    enum CodingKeys: String, CodingKey {
        case prices
        case marketCaps = "market_caps"
        case totalVolumes = "total_volumes"
    }
}
