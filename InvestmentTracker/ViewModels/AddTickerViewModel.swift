import Foundation
import Combine

/// ViewModel for adding new tickers to the portfolio.
@MainActor
final class AddTickerViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var selectedAssetType: AssetType = .stock
    @Published var targetAllocation: Double = 0.05
    @Published var quantity: Double = 0
    @Published var avgBuyPrice: Double = 0
    @Published var exchange: String = "US"
    @Published var isSearching = false
    @Published var searchResults: [SearchResult] = []
    @Published var validationError: String?

    private let persistence: PersistenceService
    private var searchTask: Task<Void, Never>?

    struct SearchResult: Identifiable {
        let id = UUID()
        let symbol: String
        let name: String
        let assetType: AssetType
        let exchange: String?
    }

    init(persistence: PersistenceService = .shared) {
        self.persistence = persistence
    }

    /// Debounced search triggered from the UI.
    func onSearchTextChanged() {
        searchTask?.cancel()

        guard searchText.count >= 2 else {
            searchResults = []
            return
        }

        searchTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000) // 300ms debounce

            guard !Task.isCancelled else { return }
            await performSearch()
        }
    }

    private func performSearch() async {
        isSearching = true
        defer { isSearching = false }

        let query = searchText.uppercased()

        // Search through known default tickers first
        let localResults = DefaultTicker.all.filter {
            $0.symbol.contains(query) || $0.displayName.uppercased().contains(query)
        }.map {
            SearchResult(
                symbol: $0.symbol,
                name: $0.displayName,
                assetType: $0.assetType,
                exchange: $0.exchange
            )
        }

        // Add common crypto matches
        let cryptoMatches: [(String, String)] = [
            ("BTC", "Bitcoin"), ("ETH", "Ethereum"), ("SOL", "Solana"),
            ("ADA", "Cardano"), ("DOT", "Polkadot"), ("AVAX", "Avalanche"),
            ("MATIC", "Polygon"), ("LINK", "Chainlink"), ("XRP", "Ripple"),
            ("DOGE", "Dogecoin"),
        ].filter { $0.0.contains(query) || $0.1.uppercased().contains(query) }
         .map { SearchResult(symbol: $0.0, name: $0.1, assetType: .crypto, exchange: nil) }

        // Combine and deduplicate
        var seen = Set<String>()
        searchResults = (localResults + cryptoMatches).filter { seen.insert($0.symbol).inserted }
    }

    func selectResult(_ result: SearchResult) {
        searchText = result.symbol
        selectedAssetType = result.assetType
        exchange = result.exchange ?? ""
    }

    func validate(existingTickers: [String]) -> Bool {
        validationError = nil

        let ticker = searchText.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        if ticker.isEmpty {
            validationError = "Please enter a ticker symbol."
            return false
        }

        if existingTickers.contains(ticker) {
            validationError = "\(ticker) is already in your portfolio."
            return false
        }

        if targetAllocation < 0 || targetAllocation > 1 {
            validationError = "Target allocation must be between 0% and 100%."
            return false
        }

        if quantity < 0 {
            validationError = "Quantity cannot be negative."
            return false
        }

        if avgBuyPrice < 0 {
            validationError = "Average buy price cannot be negative."
            return false
        }

        return true
    }

    func addTicker(existingTickers: [String]) -> PortfolioItem? {
        guard validate(existingTickers: existingTickers) else { return nil }

        let ticker = searchText.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        let displayName = searchResults.first { $0.symbol == ticker }?.name ?? ticker

        let item = PortfolioItem(
            ticker: ticker,
            displayName: displayName,
            assetType: selectedAssetType,
            exchange: exchange.isEmpty ? nil : exchange,
            quantity: quantity,
            avgBuyPrice: avgBuyPrice,
            targetAllocation: targetAllocation
        )

        persistence.addPortfolioItem(item)
        return item
    }
}
