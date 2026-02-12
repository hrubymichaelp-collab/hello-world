import Foundation

/// Backup service using Finnhub API for stocks/ETFs.
/// Free tier: 60 calls/minute.
final class FinnhubService: APIServiceProtocol, NewsServiceProtocol {
    private let baseURL = "https://finnhub.io/api/v1"
    private let session: URLSession
    private let apiKey: String

    init(session: URLSession = .apiSession, apiKey: String = APIConfig.finnhubAPIKey) {
        self.session = session
        self.apiKey = apiKey
    }

    // MARK: - Quote

    func fetchQuote(for symbol: String) async throws -> MarketData {
        let cleanSymbol = symbol.replacingOccurrences(of: ".US", with: "")
            .replacingOccurrences(of: ".UK", with: ".L")

        guard var components = URLComponents(string: "\(baseURL)/quote") else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "symbol", value: cleanSymbol),
            URLQueryItem(name: "token", value: apiKey),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let quote = try JSONDecoder().decode(FinnhubQuote.self, from: data)
        guard quote.currentPrice > 0 else { throw APIError.noData }

        return MarketData(
            ticker: symbol,
            price: quote.currentPrice,
            previousClose: quote.previousClose,
            dailyChange: quote.change,
            dailyChangePercent: quote.percentChange,
            weeklyChangePercent: 0,
            high: quote.high,
            low: quote.low,
            volume: 0,
            marketCap: nil,
            lastUpdated: Date()
        )
    }

    // MARK: - Daily History (candles)

    func fetchDailyHistory(for symbol: String, days: Int) async throws -> [PricePoint] {
        let cleanSymbol = symbol.replacingOccurrences(of: ".US", with: "")
            .replacingOccurrences(of: ".UK", with: ".L")

        let to = Int(Date().timeIntervalSince1970)
        let from = to - (days * 86400)

        guard var components = URLComponents(string: "\(baseURL)/stock/candle") else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "symbol", value: cleanSymbol),
            URLQueryItem(name: "resolution", value: "D"),
            URLQueryItem(name: "from", value: "\(from)"),
            URLQueryItem(name: "to", value: "\(to)"),
            URLQueryItem(name: "token", value: apiKey),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let candles = try JSONDecoder().decode(FinnhubCandles.self, from: data)
        guard candles.status == "ok", let timestamps = candles.timestamps else {
            throw APIError.noData
        }

        return zip(timestamps.indices, timestamps).map { (i, timestamp) in
            PricePoint(
                date: Date(timeIntervalSince1970: TimeInterval(timestamp)),
                open: candles.open?[i] ?? 0,
                high: candles.high?[i] ?? 0,
                low: candles.low?[i] ?? 0,
                close: candles.close?[i] ?? 0,
                volume: Int64(candles.volume?[i] ?? 0)
            )
        }
    }

    // MARK: - News

    func fetchNews(for symbol: String) async throws -> [NewsArticle] {
        let cleanSymbol = symbol.replacingOccurrences(of: ".US", with: "")
            .replacingOccurrences(of: ".UK", with: "")

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let to = dateFormatter.string(from: Date())
        let from = dateFormatter.string(from: Calendar.current.date(byAdding: .day, value: -7, to: Date())!)

        guard var components = URLComponents(string: "\(baseURL)/company-news") else {
            throw APIError.invalidURL
        }
        components.queryItems = [
            URLQueryItem(name: "symbol", value: cleanSymbol),
            URLQueryItem(name: "from", value: from),
            URLQueryItem(name: "to", value: to),
            URLQueryItem(name: "token", value: apiKey),
        ]
        guard let url = components.url else { throw APIError.invalidURL }

        let (data, response) = try await session.data(from: url)
        try validateResponse(response)

        let articles = try JSONDecoder().decode([FinnhubNewsArticle].self, from: data)

        return articles.prefix(10).map { article in
            NewsArticle(
                id: "\(article.id)",
                headline: article.headline,
                summary: article.summary,
                source: article.source,
                url: article.url,
                publishedAt: Date(timeIntervalSince1970: TimeInterval(article.datetime)),
                sentiment: nil,
                relatedTickers: article.related.components(separatedBy: ",")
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

private struct FinnhubQuote: Decodable {
    let currentPrice: Double
    let change: Double
    let percentChange: Double
    let high: Double
    let low: Double
    let open: Double
    let previousClose: Double

    enum CodingKeys: String, CodingKey {
        case currentPrice = "c"
        case change = "d"
        case percentChange = "dp"
        case high = "h"
        case low = "l"
        case open = "o"
        case previousClose = "pc"
    }
}

private struct FinnhubCandles: Decodable {
    let close: [Double]?
    let high: [Double]?
    let low: [Double]?
    let open: [Double]?
    let status: String
    let timestamps: [Int]?
    let volume: [Double]?

    enum CodingKeys: String, CodingKey {
        case close = "c"
        case high = "h"
        case low = "l"
        case open = "o"
        case status = "s"
        case timestamps = "t"
        case volume = "v"
    }
}

private struct FinnhubNewsArticle: Decodable {
    let id: Int
    let headline: String
    let summary: String
    let source: String
    let url: String
    let datetime: Int
    let related: String
}
