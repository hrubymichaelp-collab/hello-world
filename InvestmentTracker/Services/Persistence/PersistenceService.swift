import Foundation
import Combine
import SwiftData

/// Manages SwiftData persistence for portfolio items and user settings.
@MainActor
final class PersistenceService {
    static let shared = PersistenceService()

    let modelContainer: ModelContainer
    let modelContext: ModelContext

    init() {
        let schema = Schema([PortfolioItem.self])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            allowsSave: true
        )

        do {
            modelContainer = try ModelContainer(for: schema, configurations: [modelConfiguration])
            modelContext = modelContainer.mainContext
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    // MARK: - Portfolio CRUD

    func fetchPortfolioItems() -> [PortfolioItem] {
        let descriptor = FetchDescriptor<PortfolioItem>(
            sortBy: [SortDescriptor(\.ticker)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func addPortfolioItem(_ item: PortfolioItem) {
        modelContext.insert(item)
        save()
    }

    func deletePortfolioItem(_ item: PortfolioItem) {
        modelContext.delete(item)
        save()
    }

    func save() {
        do {
            try modelContext.save()
        } catch {
            print("Failed to save context: \(error)")
        }
    }

    /// Seed default tickers if portfolio is empty.
    func seedDefaultTickersIfNeeded() {
        let existing = fetchPortfolioItems()
        guard existing.isEmpty else { return }

        for ticker in DefaultTicker.all {
            let item = PortfolioItem(
                ticker: ticker.symbol,
                displayName: ticker.displayName,
                assetType: ticker.assetType,
                exchange: ticker.exchange,
                quantity: 0,
                avgBuyPrice: 0,
                targetAllocation: 1.0 / Double(DefaultTicker.all.count)
            )
            modelContext.insert(item)
        }
        save()
    }
}

/// UserDefaults-backed settings store.
final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()

    private let defaults = UserDefaults.standard

    @Published var investmentPlan: InvestmentPlan {
        didSet { savePlan() }
    }

    @Published var isDarkMode: Bool {
        didSet { defaults.set(isDarkMode, forKey: "isDarkMode") }
    }

    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: "notificationsEnabled") }
    }

    init() {
        self.isDarkMode = defaults.bool(forKey: "isDarkMode")
        self.notificationsEnabled = defaults.bool(forKey: "notificationsEnabled")

        if let data = defaults.data(forKey: "investmentPlan"),
           let plan = try? JSONDecoder().decode(InvestmentPlan.self, from: data) {
            self.investmentPlan = plan
        } else {
            self.investmentPlan = .default
        }
    }

    private func savePlan() {
        if let data = try? JSONEncoder().encode(investmentPlan) {
            defaults.set(data, forKey: "investmentPlan")
        }
    }
}
