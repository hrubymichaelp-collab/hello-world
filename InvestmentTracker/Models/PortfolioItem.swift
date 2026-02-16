import Foundation
import SwiftData

@Model
final class PortfolioItem: Identifiable {
    @Attribute(.unique) var ticker: String
    var displayName: String
    var assetTypeRaw: String
    var exchange: String?
    var quantity: Double
    var avgBuyPrice: Double
    var targetAllocation: Double
    var dateAdded: Date
    var notes: String?

    var assetType: AssetType {
        get { AssetType(rawValue: assetTypeRaw) ?? .stock }
        set { assetTypeRaw = newValue.rawValue }
    }

    /// Full ticker symbol including exchange suffix (e.g., "ADBE.US").
    var fullSymbol: String {
        if let exchange = exchange, !exchange.isEmpty {
            return "\(ticker).\(exchange)"
        }
        return ticker
    }

    var totalInvested: Double {
        quantity * avgBuyPrice
    }

    init(
        ticker: String,
        displayName: String,
        assetType: AssetType,
        exchange: String? = nil,
        quantity: Double = 0,
        avgBuyPrice: Double = 0,
        targetAllocation: Double = 0,
        dateAdded: Date = .now,
        notes: String? = nil
    ) {
        self.ticker = ticker
        self.displayName = displayName
        self.assetTypeRaw = assetType.rawValue
        self.exchange = exchange
        self.quantity = quantity
        self.avgBuyPrice = avgBuyPrice
        self.targetAllocation = targetAllocation
        self.dateAdded = dateAdded
        self.notes = notes
    }
}
