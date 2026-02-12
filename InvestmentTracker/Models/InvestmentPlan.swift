import Foundation

/// Monthly investment plan configuration.
struct InvestmentPlan: Codable {
    var monthlyBudget: Double
    var preferredInvestDay: InvestDay
    var dcaFrequency: DCAFrequency
    var riskTolerance: RiskTolerance

    static let `default` = InvestmentPlan(
        monthlyBudget: 230.0,
        preferredInvestDay: .monday,
        dcaFrequency: .weekly,
        riskTolerance: .moderate
    )
}

enum InvestDay: String, Codable, CaseIterable, Identifiable {
    case monday, tuesday, wednesday, thursday, friday

    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }
}

enum DCAFrequency: String, Codable, CaseIterable, Identifiable {
    case weekly
    case biweekly
    case monthly

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .weekly: return "Weekly"
        case .biweekly: return "Bi-weekly"
        case .monthly: return "Monthly"
        }
    }

    var investmentsPerMonth: Double {
        switch self {
        case .weekly: return 4.33
        case .biweekly: return 2.17
        case .monthly: return 1.0
        }
    }
}

enum RiskTolerance: String, Codable, CaseIterable, Identifiable {
    case conservative
    case moderate
    case aggressive

    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }

    var maxCryptoAllocation: Double {
        switch self {
        case .conservative: return 0.05
        case .moderate: return 0.15
        case .aggressive: return 0.30
        }
    }
}

/// A single investment recommendation.
struct InvestmentRecommendation: Identifiable {
    let id = UUID()
    let ticker: String
    let displayName: String
    let suggestedAmount: Double
    let rationale: String
    let sentiment: Sentiment
    let confidenceScore: Double // 0.0 to 1.0
    let isTopPick: Bool

    var formattedRecommendation: String {
        if isTopPick {
            return "🎯 THIS WEEK'S TOP PICK: \(ticker) - $\(String(format: "%.0f", suggestedAmount)) investment recommended because \(rationale)"
        }
        return "\(ticker): $\(String(format: "%.0f", suggestedAmount)) - \(rationale)"
    }
}

/// DCA schedule entry for calendar display.
struct DCAScheduleEntry: Identifiable {
    let id = UUID()
    let date: Date
    let allocations: [TickerAllocation]
    let totalAmount: Double
}

struct TickerAllocation: Identifiable {
    let id = UUID()
    let ticker: String
    let amount: Double
    let percentage: Double
}
