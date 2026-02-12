import Foundation
import Combine

/// Market analysis engine that generates investment recommendations
/// based on technical indicators, sentiment, and portfolio allocation.
@MainActor
final class InvestmentAdvisor: ObservableObject {
    @Published var weeklyTopPicks: [InvestmentRecommendation] = []
    @Published var portfolioHealth: PortfolioHealth = .balanced
    @Published var isAnalyzing = false

    private let priceService: PriceService

    init(priceService: PriceService = .shared) {
        self.priceService = priceService
    }

    enum PortfolioHealth: String {
        case underweight = "Underweight"
        case balanced = "Balanced"
        case overweight = "Overweight"
        case concentrated = "Concentrated"

        var color: String {
            switch self {
            case .balanced: return "accentGreen"
            case .underweight, .overweight: return "orange"
            case .concentrated: return "red"
            }
        }
    }

    /// Generate the "Top 3 Recommended" weekly picks.
    func generateWeeklyPicks(
        for items: [PortfolioItem],
        budget: Double = 230
    ) async -> [InvestmentRecommendation] {
        isAnalyzing = true
        defer { isAnalyzing = false }

        let marketData = priceService.marketDataCache
        var scoredItems: [(PortfolioItem, Double, MarketData)] = []

        for item in items {
            guard let data = marketData[item.ticker] else { continue }

            var score = 0.0

            // 1. Value Score: favor items that have dipped
            score += valuationScore(data: data)

            // 2. Momentum Score: moderate momentum is good for DCA
            score += momentumScore(data: data)

            // 3. Allocation Gap Score: favor underweight positions
            score += allocationScore(item: item, data: data, allItems: items)

            // 4. Volatility Score: moderate volatility = more DCA benefit
            score += volatilityScore(data: data)

            scoredItems.append((item, score, data))
        }

        // Sort by score descending
        scoredItems.sort { $0.1 > $1.1 }

        // Top 3
        let perItemBudget = budget / 3.0
        weeklyTopPicks = scoredItems.prefix(3).enumerated().map { (index, entry) in
            let (item, score, data) = entry
            let sentiment = deriveSentiment(data: data)
            let amount = index == 0 ? max(50, perItemBudget * 1.3) : perItemBudget * 0.85

            return InvestmentRecommendation(
                ticker: item.ticker,
                displayName: item.displayName,
                suggestedAmount: min(amount, budget),
                rationale: buildRationale(item: item, data: data, score: score),
                sentiment: sentiment,
                confidenceScore: min(1.0, score / 4.0),
                isTopPick: index == 0
            )
        }

        return weeklyTopPicks
    }

    /// Assess overall portfolio health.
    func assessPortfolioHealth(items: [PortfolioItem]) -> PortfolioHealth {
        guard !items.isEmpty else { return .balanced }

        let marketData = priceService.marketDataCache
        let totalValue = items.reduce(0.0) { total, item in
            let price = marketData[item.ticker]?.price ?? item.avgBuyPrice
            return total + item.quantity * price
        }

        guard totalValue > 0 else { return .underweight }

        // Check concentration
        let maxWeight = items.map { item -> Double in
            let price = marketData[item.ticker]?.price ?? item.avgBuyPrice
            return (item.quantity * price) / totalValue
        }.max() ?? 0

        if maxWeight > 0.4 {
            portfolioHealth = .concentrated
            return .concentrated
        }

        // Check asset type balance
        let cryptoWeight = items
            .filter { $0.assetType == .crypto }
            .reduce(0.0) { total, item in
                let price = marketData[item.ticker]?.price ?? item.avgBuyPrice
                return total + (item.quantity * price) / totalValue
            }

        if cryptoWeight > 0.3 {
            portfolioHealth = .overweight
            return .overweight
        }

        let investedCount = items.filter { $0.quantity > 0 }.count
        if Double(investedCount) / Double(items.count) < 0.3 {
            portfolioHealth = .underweight
            return .underweight
        }

        portfolioHealth = .balanced
        return .balanced
    }

    // MARK: - Scoring Components

    private func valuationScore(data: MarketData) -> Double {
        var score = 0.0

        // Daily dip scoring
        if data.dailyChangePercent < -3 { score += 1.0 }
        else if data.dailyChangePercent < -1 { score += 0.6 }
        else if data.dailyChangePercent < 0 { score += 0.3 }

        // Weekly dip scoring
        if data.weeklyChangePercent < -7 { score += 1.0 }
        else if data.weeklyChangePercent < -3 { score += 0.6 }
        else if data.weeklyChangePercent < 0 { score += 0.3 }

        return score
    }

    private func momentumScore(data: MarketData) -> Double {
        // Moderate positive momentum is favorable
        if data.weeklyChangePercent > 10 { return 0.2 }   // Possibly overextended
        if data.weeklyChangePercent > 5 { return 0.5 }
        if data.weeklyChangePercent > 0 { return 0.8 }
        if data.weeklyChangePercent > -5 { return 0.6 }    // Slight pullback = opportunity
        return 0.3
    }

    private func allocationScore(item: PortfolioItem, data: MarketData, allItems: [PortfolioItem]) -> Double {
        let marketData = priceService.marketDataCache
        let totalValue = allItems.reduce(0.0) { total, i in
            let price = marketData[i.ticker]?.price ?? i.avgBuyPrice
            return total + i.quantity * price
        }

        guard totalValue > 0 else {
            return item.quantity == 0 ? 1.0 : 0.5
        }

        let currentWeight = (item.quantity * data.price) / totalValue
        let gap = item.targetAllocation - currentWeight

        if gap > 0.1 { return 1.0 }
        if gap > 0.05 { return 0.7 }
        if gap > 0 { return 0.4 }
        return 0.1  // Already at or over target
    }

    private func volatilityScore(data: MarketData) -> Double {
        let range = data.high - data.low
        guard data.price > 0 else { return 0.5 }
        let rangePct = (range / data.price) * 100

        if rangePct > 5 { return 0.8 }   // High vol = more DCA benefit
        if rangePct > 2 { return 0.6 }
        return 0.3
    }

    // MARK: - Helpers

    private func deriveSentiment(data: MarketData) -> Sentiment {
        if data.dailyChangePercent > 1 && data.weeklyChangePercent > 2 { return .bullish }
        if data.dailyChangePercent < -1 && data.weeklyChangePercent < -2 { return .bearish }
        return .neutral
    }

    private func buildRationale(item: PortfolioItem, data: MarketData, score: Double) -> String {
        var parts: [String] = []

        if data.dailyChangePercent < -2 {
            parts.append("down \(String(format: "%.1f%%", abs(data.dailyChangePercent))) today creating a dip-buy opportunity")
        }
        if data.weeklyChangePercent < -5 {
            parts.append("\(String(format: "%.1f%%", abs(data.weeklyChangePercent))) weekly pullback suggests undervaluation")
        }
        if data.weeklyChangePercent > 5 {
            parts.append("strong \(String(format: "%.1f%%", data.weeklyChangePercent)) weekly momentum")
        }
        if item.quantity == 0 {
            parts.append("initiating a position for diversification")
        }

        if parts.isEmpty {
            parts.append("solid fundamentals with consistent DCA accumulation benefits")
        }

        return parts.joined(separator: "; ")
    }
}
