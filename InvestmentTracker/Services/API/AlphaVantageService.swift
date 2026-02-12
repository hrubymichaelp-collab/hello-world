import Foundation

/// Service for fetching stock and ETF data from Alpha Vantage API.
/// Free tier: 25 requests/day.
final class AlphaVantageService: APIServiceProtocol {
    private let baseURL = "https://www.alphavantage.co/query"
    private let session: URLSession
    private let apiKey: String

    init(session: URLSession = .apiSession, apiKey: String = APIConfig.alphaVantageAPIKey) {
        self.session = session
        self.apiKey = apiKey
    }

    // MARK: - Global Quote

    func fetchQuote(for symbol: String) async throws -> MarketData {
        let cleanSymbol = symbol.replacingOccurrences(of: ".US", with: "")
            .replacingOccurrences(of: ".UK", with: ".LON")

        guard var components = URLComponents(string: baseURL) else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "function", value: "GLOBAL_QUOTE"),
            URLQueryItem(name: "symbol", value: cleanSymbol),
            URLQueryItem(name: "apikey", value: apiKey),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let decoded = try JSONDecoder().decode(AlphaVantageQuoteResponse.self, from: data)
        guard let quote = decoded.globalQuote else {
            throw APIError.noData
        }
        return quote.toMarketData(ticker: symbol)
    }

    // MARK: - Daily History

    func fetchDailyHistory(for symbol: String, days: Int) async throws -> [PricePoint] {
        let cleanSymbol = symbol.replacingOccurrences(of: ".US", with: "")
            .replacingOccurrences(of: ".UK", with: ".LON")

        let outputSize = days > 100 ? "full" : "compact"
        guard var components = URLComponents(string: baseURL) else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "function", value: "TIME_SERIES_DAILY"),
            URLQueryItem(name: "symbol", value: cleanSymbol),
            URLQueryItem(name: "outputsize", value: outputSize),
            URLQueryItem(name: "apikey", value: apiKey),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let decoded = try JSONDecoder().decode(AlphaVantageDailyResponse.self, from: data)
        guard let timeSeries = decoded.timeSeries else {
            throw APIError.noData
        }

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        return timeSeries.compactMap { (dateString, values) -> PricePoint? in
            guard let date = dateFormatter.date(from: dateString) else { return nil }
            return PricePoint(
                date: date,
                open: Double(values.open) ?? 0,
                high: Double(values.high) ?? 0,
                low: Double(values.low) ?? 0,
                close: Double(values.close) ?? 0,
                volume: Int64(values.volume) ?? 0
            )
        }
        .sorted { $0.date < $1.date }
        .suffix(days)
        .map { $0 }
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

private struct AlphaVantageQuoteResponse: Decodable {
    let globalQuote: GlobalQuote?

    enum CodingKeys: String, CodingKey {
        case globalQuote = "Global Quote"
    }
}

private struct GlobalQuote: Decodable {
    let symbol: String
    let open: String
    let high: String
    let low: String
    let price: String
    let volume: String
    let latestTradingDay: String
    let previousClose: String
    let change: String
    let changePercent: String

    enum CodingKeys: String, CodingKey {
        case symbol = "01. symbol"
        case open = "02. open"
        case high = "03. high"
        case low = "04. low"
        case price = "05. price"
        case volume = "06. volume"
        case latestTradingDay = "07. latest trading day"
        case previousClose = "08. previous close"
        case change = "09. change"
        case changePercent = "10. change percent"
    }

    func toMarketData(ticker: String) -> MarketData {
        let priceVal = Double(price) ?? 0
        let prevClose = Double(previousClose) ?? 0
        let changeVal = Double(change) ?? 0
        let changePctStr = changePercent.replacingOccurrences(of: "%", with: "")
        let changePct = Double(changePctStr) ?? 0

        return MarketData(
            ticker: ticker,
            price: priceVal,
            previousClose: prevClose,
            dailyChange: changeVal,
            dailyChangePercent: changePct,
            weeklyChangePercent: 0, // Requires additional API call
            high: Double(high) ?? 0,
            low: Double(low) ?? 0,
            volume: Int64(volume) ?? 0,
            marketCap: nil,
            lastUpdated: Date()
        )
    }
}

private struct AlphaVantageDailyResponse: Decodable {
    let timeSeries: [String: DailyValues]?

    enum CodingKeys: String, CodingKey {
        case timeSeries = "Time Series (Daily)"
    }
}

private struct DailyValues: Decodable {
    let open: String
    let high: String
    let low: String
    let close: String
    let volume: String

    enum CodingKeys: String, CodingKey {
        case open = "1. open"
        case high = "2. high"
        case low = "3. low"
        case close = "4. close"
        case volume = "5. volume"
    }
}
