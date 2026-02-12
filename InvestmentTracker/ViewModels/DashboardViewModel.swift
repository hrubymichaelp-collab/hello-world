import Foundation
import SwiftData
import Combine

/// ViewModel for the main dashboard view.
@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var portfolioItems: [PortfolioItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var searchText = ""
    @Published var selectedFilter: AssetType?

    private let priceService: PriceService
    private let persistence: PersistenceService

    var marketData: [String: MarketData] {
        priceService.marketDataCache
    }

    var totalPortfolioValue: Double {
        priceService.totalPortfolioValue(for: portfolioItems)
    }

    var totalDailyPnL: Double {
        priceService.totalDailyPnL(for: portfolioItems)
    }

    var totalDailyPnLPercent: Double {
        let totalValue = totalPortfolioValue
        guard totalValue > 0 else { return 0 }
        return (totalDailyPnL / (totalValue - totalDailyPnL)) * 100
    }

    var totalInvested: Double {
        portfolioItems.reduce(0) { $0 + $1.totalInvested }
    }

    var totalGainLoss: Double {
        totalPortfolioValue - totalInvested
    }

    var filteredItems: [PortfolioItem] {
        var items = portfolioItems

        if let filter = selectedFilter {
            items = items.filter { $0.assetType == filter }
        }

        if !searchText.isEmpty {
            items = items.filter {
                $0.ticker.localizedCaseInsensitiveContains(searchText) ||
                $0.displayName.localizedCaseInsensitiveContains(searchText)
            }
        }

        return items
    }

    init(priceService: PriceService = .shared, persistence: PersistenceService = .shared) {
        self.priceService = priceService
        self.persistence = persistence
    }

    func loadPortfolio() {
        persistence.seedDefaultTickersIfNeeded()
        portfolioItems = persistence.fetchPortfolioItems()
    }

    func refreshPrices() async {
        isLoading = true
        errorMessage = nil

        await priceService.fetchAllQuotes(for: portfolioItems)

        if let error = priceService.lastError {
            errorMessage = error.errorDescription
        }
        isLoading = false
    }

    func deleteItem(_ item: PortfolioItem) {
        persistence.deletePortfolioItem(item)
        portfolioItems.removeAll { $0.ticker == item.ticker }
    }

    func marketDataFor(_ item: PortfolioItem) -> MarketData? {
        marketData[item.ticker]
    }

    func currentValue(for item: PortfolioItem) -> Double {
        let price = marketData[item.ticker]?.price ?? item.avgBuyPrice
        return item.quantity * price
    }
}
