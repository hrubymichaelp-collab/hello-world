import SwiftUI

/// Main dashboard view with portfolio summary and ticker grid.
struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var showingAddTicker = false
    @State private var showingInvestmentPlan = false
    @State private var selectedItem: PortfolioItem?
    @Environment(\.colorScheme) var colorScheme

    private let columns = [
        GridItem(.adaptive(minimum: 160, maximum: 220), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Portfolio Summary
                    if viewModel.isLoading && viewModel.marketData.isEmpty {
                        PortfolioSummarySkeleton()
                            .padding(.horizontal)
                    } else {
                        PortfolioSummaryCard(
                            totalValue: viewModel.totalPortfolioValue,
                            dailyPnL: viewModel.totalDailyPnL,
                            dailyPnLPercent: viewModel.totalDailyPnLPercent,
                            totalInvested: viewModel.totalInvested,
                            totalGainLoss: viewModel.totalGainLoss
                        )
                        .padding(.horizontal)
                        .animation(.spring(response: 0.4), value: viewModel.totalPortfolioValue)
                    }

                    // Quick Actions
                    quickActionsBar
                        .padding(.horizontal)

                    // Filter Bar
                    filterBar
                        .padding(.horizontal)

                    // Error Banner
                    if let error = viewModel.errorMessage {
                        errorBanner(error)
                            .padding(.horizontal)
                    }

                    // Ticker Grid
                    if viewModel.isLoading && viewModel.marketData.isEmpty {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(0..<6, id: \.self) { _ in
                                TickerCardSkeleton()
                            }
                        }
                        .padding(.horizontal)
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(viewModel.filteredItems) { item in
                                TickerCardView(
                                    item: item,
                                    marketData: viewModel.marketDataFor(item)
                                )
                                .onTapGesture {
                                    #if os(iOS)
                                    let generator = UIImpactFeedbackGenerator(style: .light)
                                    generator.impactOccurred()
                                    #endif
                                    selectedItem = item
                                }
                                .contextMenu {
                                    Button(role: .destructive) {
                                        withAnimation(.easeInOut) {
                                            viewModel.deleteItem(item)
                                        }
                                    } label: {
                                        Label("Remove", systemImage: "trash")
                                    }
                                }
                                .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .padding(.horizontal)
                        .animation(.spring(response: 0.3), value: viewModel.filteredItems.count)
                    }
                }
                .padding(.vertical)
            }
            .background(Color.adaptiveBackground(colorScheme))
            .navigationTitle("Portfolio")
            .searchable(text: $viewModel.searchText, prompt: "Search tickers")
            .refreshable {
                await viewModel.refreshPrices()
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingAddTicker = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.accentGreen)
                    }
                }
            }
            .sheet(isPresented: $showingAddTicker) {
                AddTickerSheet(
                    existingTickers: viewModel.portfolioItems.map { $0.ticker },
                    onAdd: { item in
                        viewModel.portfolioItems.append(item)
                        Task { await viewModel.refreshPrices() }
                    }
                )
            }
            .sheet(item: $selectedItem) { item in
                NavigationStack {
                    TickerDetailView(item: item)
                }
            }
            .sheet(isPresented: $showingInvestmentPlan) {
                NavigationStack {
                    InvestmentPlanView(portfolioItems: viewModel.portfolioItems)
                }
            }
            .task {
                viewModel.loadPortfolio()
                await viewModel.refreshPrices()
            }
        }
    }

    // MARK: - Quick Actions

    private var quickActionsBar: some View {
        HStack(spacing: 12) {
            QuickActionButton(
                title: "Add Ticker",
                icon: "plus",
                color: .accentGreen
            ) {
                showingAddTicker = true
            }

            QuickActionButton(
                title: "Invest",
                icon: "dollarsign.circle",
                color: .accentGreenLight
            ) {
                showingInvestmentPlan = true
            }

            QuickActionButton(
                title: "Refresh",
                icon: "arrow.clockwise",
                color: .textSecondary
            ) {
                Task { await viewModel.refreshPrices() }
            }
        }
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                FilterChip(title: "All", isSelected: viewModel.selectedFilter == nil) {
                    viewModel.selectedFilter = nil
                }

                ForEach(AssetType.allCases) { type in
                    FilterChip(
                        title: type.displayName,
                        isSelected: viewModel.selectedFilter == type
                    ) {
                        viewModel.selectedFilter = type
                    }
                }
            }
        }
    }

    private func errorBanner(_ message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.accentOrange)
            Text(message)
                .font(.caption)
                .foregroundColor(.textSecondary)
            Spacer()
            Button("Retry") {
                Task { await viewModel.refreshPrices() }
            }
            .font(.caption)
            .foregroundColor(.accentGreen)
        }
        .padding(12)
        .background(Color.accentOrange.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - Supporting Views

struct QuickActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundColor(color)
                Text(title)
                    .font(.caption2)
                    .foregroundColor(.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color.opacity(0.08))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }
}

struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .semibold : .regular)
                .foregroundColor(isSelected ? .white : .textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(isSelected ? Color.accentGreen : Color.creamDark)
                .cornerRadius(16)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}

#Preview {
    DashboardView()
}
