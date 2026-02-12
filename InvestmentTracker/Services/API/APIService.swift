import Foundation

/// Errors that can occur during API operations.
enum APIError: LocalizedError {
    case invalidURL
    case networkError(Error)
    case decodingError(Error)
    case rateLimitExceeded
    case noData
    case httpError(statusCode: Int)
    case apiKeyMissing
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .decodingError(let error):
            return "Failed to decode response: \(error.localizedDescription)"
        case .rateLimitExceeded:
            return "API rate limit exceeded. Try again later."
        case .noData:
            return "No data received"
        case .httpError(let code):
            return "HTTP error: \(code)"
        case .apiKeyMissing:
            return "API key not configured. Please add your API key in Settings."
        case .unknown(let message):
            return message
        }
    }
}

/// Protocol for all API services.
protocol APIServiceProtocol {
    func fetchQuote(for symbol: String) async throws -> MarketData
    func fetchDailyHistory(for symbol: String, days: Int) async throws -> [PricePoint]
}

/// Protocol for news-providing services.
protocol NewsServiceProtocol {
    func fetchNews(for symbol: String) async throws -> [NewsArticle]
}

/// Configuration loader for API keys stored in Config.xcconfig.
struct APIConfig {
    /// In production, read from Info.plist (populated from xcconfig).
    /// Falls back to environment variable or empty string.
    static var alphaVantageAPIKey: String {
        if let key = Bundle.main.infoDictionary?["ALPHA_VANTAGE_API_KEY"] as? String, !key.isEmpty {
            return key
        }
        if let key = ProcessInfo.processInfo.environment["ALPHA_VANTAGE_API_KEY"], !key.isEmpty {
            return key
        }
        return "demo" // Alpha Vantage allows "demo" for limited testing
    }

    static var finnhubAPIKey: String {
        if let key = Bundle.main.infoDictionary?["FINNHUB_API_KEY"] as? String, !key.isEmpty {
            return key
        }
        if let key = ProcessInfo.processInfo.environment["FINNHUB_API_KEY"], !key.isEmpty {
            return key
        }
        return ""
    }
}

/// Shared URLSession configuration for API requests.
extension URLSession {
    static let apiSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        config.requestCachePolicy = .reloadRevalidatingCacheData
        return URLSession(configuration: config)
    }()
}
