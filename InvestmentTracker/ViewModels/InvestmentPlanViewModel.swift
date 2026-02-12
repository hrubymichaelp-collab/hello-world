import Foundation
import Combine

/// ViewModel for the investment plan and DCA calculator.
@MainActor
final class InvestmentPlanViewModel: ObservableObject {
    @Published var plan: InvestmentPlan
    @Published var recommendations: [InvestmentRecommendation] = []
    @Published var dcaSchedule: [DCAScheduleEntry] = []
    @Published var isAnalyzing = false

    private let priceService: PriceService
    private let settings: SettingsStore

    var topPick: InvestmentRecommendation? {
        recommendations.first { $0.isTopPick }
    }

    var amountPerInvestment: Double {
        plan.monthlyBudget / plan.dcaFrequency.investmentsPerMonth
    }

    init(
        priceService: PriceService = .shared,
        settings: SettingsStore = .shared
    ) {
        self.priceService = priceService
        self.settings = settings
        self.plan = settings.investmentPlan
    }

    func savePlan() {
        settings.investmentPlan = plan
    }

    func generateRecommendations(for items: [PortfolioItem]) async {
        isAnalyzing = true
        defer { isAnalyzing = false }

        let marketData = priceService.marketDataCache
        var recs: [InvestmentRecommendation] = []

        // Analyze each portfolio item
        for item in items {
            guard let data = marketData[item.ticker] else { continue }

            let score = calculateOpportunityScore(item: item, data: data)
            let suggestedAmount = calculateSuggestedAmount(
                item: item,
                score: score,
                totalBudget: amountPerInvestment,
                totalItems: items.count
            )

            let sentiment = deriveSentiment(from: data)
            let rationale = generateRationale(item: item, data: data, sentiment: sentiment)

            recs.append(InvestmentRecommendation(
                ticker: item.ticker,
                displayName: item.displayName,
                suggestedAmount: suggestedAmount,
                rationale: rationale,
                sentiment: sentiment,
                confidenceScore: score,
                isTopPick: false
            ))
        }

        // Sort by opportunity score and mark top pick
        recs.sort { $0.confidenceScore > $1.confidenceScore }
        if let topRec = recs.first {
            recs[0] = InvestmentRecommendation(
                ticker: topRec.ticker,
                displayName: topRec.displayName,
                suggestedAmount: max(50, topRec.suggestedAmount),
                rationale: topRec.rationale,
                sentiment: topRec.sentiment,
                confidenceScore: topRec.confidenceScore,
                isTopPick: true
            )
        }

        recommendations = recs
        dcaSchedule = generateDCASchedule(recommendations: recs)
    }

    // MARK: - Scoring

    private func calculateOpportunityScore(item: PortfolioItem, data: MarketData) -> Double {
        var score = 0.5 // Base score

        // Price momentum: favor dips for buying
        if data.dailyChangePercent < -2 {
            score += 0.15 // Significant dip = buying opportunity
        } else if data.dailyChangePercent < 0 {
            score += 0.05
        }

        if data.weeklyChangePercent < -5 {
            score += 0.15 // Weekly dip
        } else if data.weeklyChangePercent < 0 {
            score += 0.05
        }

        // Allocation gap: favor underweight positions
        let currentWeight = item.quantity * data.price
        let gap = item.targetAllocation - (currentWeight > 0 ? 0.5 : 0) // Simplified
        if gap > 0.1 {
            score += 0.15
        }

        // Cap score at 1.0
        return min(1.0, max(0.0, score))
    }

    private func calculateSuggestedAmount(
        item: PortfolioItem,
        score: Double,
        totalBudget: Double,
        totalItems: Int
    ) -> Double {
        let baseAmount = totalBudget / Double(max(1, totalItems))
        let adjusted = baseAmount * (0.5 + score)
        return (adjusted * 100).rounded() / 100 // Round to cents
    }

    private func deriveSentiment(from data: MarketData) -> Sentiment {
        if data.dailyChangePercent > 1 && data.weeklyChangePercent > 3 {
            return .bullish
        } else if data.dailyChangePercent < -1 && data.weeklyChangePercent < -3 {
            return .bearish
        }
        return .neutral
    }

    private func generateRationale(item: PortfolioItem, data: MarketData, sentiment: Sentiment) -> String {
        var reasons: [String] = []

        if data.dailyChangePercent < -2 {
            reasons.append("trading at a \(String(format: "%.1f", abs(data.dailyChangePercent)))% daily discount")
        }
        if data.weeklyChangePercent < -5 {
            reasons.append("down \(String(format: "%.1f", abs(data.weeklyChangePercent)))% this week creating a value entry point")
        }
        if data.weeklyChangePercent > 5 {
            reasons.append("strong momentum with \(String(format: "%.1f", data.weeklyChangePercent))% weekly gain")
        }

        if item.quantity == 0 {
            reasons.append("starting a new position for portfolio diversification")
        }

        if reasons.isEmpty {
            reasons.append("maintaining consistent DCA allocation for long-term growth")
        }

        return reasons.joined(separator: ", ")
    }

    // MARK: - DCA Schedule

    private func generateDCASchedule(recommendations: [InvestmentRecommendation]) -> [DCAScheduleEntry] {
        var entries: [DCAScheduleEntry] = []
        let calendar = Calendar.current

        let weekdayTarget: Int = {
            switch plan.preferredInvestDay {
            case .monday: return 2
            case .tuesday: return 3
            case .wednesday: return 4
            case .thursday: return 5
            case .friday: return 6
            }
        }()

        var currentDate = Date()

        let numberOfEntries: Int = {
            switch plan.dcaFrequency {
            case .weekly: return 4
            case .biweekly: return 2
            case .monthly: return 1
            }
        }()

        for _ in 0..<numberOfEntries {
            // Find next target weekday
            while calendar.component(.weekday, from: currentDate) != weekdayTarget {
                currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
            }

            let allocations = recommendations.prefix(5).map { rec in
                TickerAllocation(
                    ticker: rec.ticker,
                    amount: rec.suggestedAmount,
                    percentage: rec.suggestedAmount / amountPerInvestment * 100
                )
            }

            entries.append(DCAScheduleEntry(
                date: currentDate,
                allocations: allocations,
                totalAmount: amountPerInvestment
            ))

            // Move to next investment date
            let daysToAdd: Int = plan.dcaFrequency == .weekly ? 7 : 14
            currentDate = calendar.date(byAdding: .day, value: daysToAdd, to: currentDate)!
        }

        return entries
    }
}
