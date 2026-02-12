import Foundation

/// Represents the type of financial asset being tracked.
enum AssetType: String, Codable, CaseIterable, Identifiable {
    case stock
    case etf
    case crypto

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .stock: return "Stock"
        case .etf: return "ETF"
        case .crypto: return "Crypto"
        }
    }

    var iconName: String {
        switch self {
        case .stock: return "chart.line.uptrend.xyaxis"
        case .etf: return "chart.pie"
        case .crypto: return "bitcoinsign.circle"
        }
    }
}

/// Market sentiment indicator for a given asset.
enum Sentiment: String, Codable, CaseIterable {
    case bullish = "BULL"
    case bearish = "BEAR"
    case neutral = "NEUTRAL"

    var emoji: String {
        switch self {
        case .bullish: return "🟢"
        case .bearish: return "🔴"
        case .neutral: return "🟡"
        }
    }

    var color: String {
        switch self {
        case .bullish: return "accentGreen"
        case .bearish: return "red"
        case .neutral: return "orange"
        }
    }
}

/// Predefined ticker configuration for the default portfolio.
struct DefaultTicker {
    let symbol: String
    let displayName: String
    let assetType: AssetType
    let exchange: String?

    static let all: [DefaultTicker] = [
        DefaultTicker(symbol: "ADBE", displayName: "Adobe Inc.", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "GOOGL", displayName: "Alphabet Inc.", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "CNDX", displayName: "NASDAQ 100 ETF", assetType: .etf, exchange: "UK"),
        DefaultTicker(symbol: "NVO", displayName: "Novo Nordisk", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "SPY5", displayName: "S&P 500 ETF", assetType: .etf, exchange: "UK"),
        DefaultTicker(symbol: "SFM", displayName: "Sprouts Farmers Market", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "AMD", displayName: "AMD Inc.", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "BTC", displayName: "Bitcoin", assetType: .crypto, exchange: nil),
        DefaultTicker(symbol: "NVDA", displayName: "NVIDIA Corp.", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "ETH", displayName: "Ethereum", assetType: .crypto, exchange: nil),
        DefaultTicker(symbol: "AMZN", displayName: "Amazon.com", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "LLY", displayName: "Eli Lilly", assetType: .stock, exchange: "US"),
        DefaultTicker(symbol: "META", displayName: "Meta Platforms", assetType: .stock, exchange: "US"),
    ]
}
