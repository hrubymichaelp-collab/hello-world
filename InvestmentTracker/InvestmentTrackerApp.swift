import SwiftUI
import SwiftData

/// Main entry point for the InvestmentTracker app.
/// Supports iOS 17+ and macOS 14+ via Mac Catalyst / native macOS.
@main
struct InvestmentTrackerApp: App {
    @StateObject private var settings = SettingsStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .preferredColorScheme(settings.isDarkMode ? .dark : nil)
        }
        .modelContainer(PersistenceService.shared.modelContainer)

        #if os(macOS)
        Settings {
            SettingsView()
                .environmentObject(settings)
        }
        #endif
    }
}

/// Root content view that wraps the dashboard with tab navigation on iOS.
struct ContentView: View {
    @EnvironmentObject var settings: SettingsStore

    var body: some View {
        #if os(iOS)
        TabView {
            DashboardView()
                .tabItem {
                    Label("Portfolio", systemImage: "chart.pie")
                }

            InvestmentPlanView(portfolioItems: PersistenceService.shared.fetchPortfolioItems())
                .tabItem {
                    Label("Invest", systemImage: "dollarsign.circle")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
        .tint(.accentGreen)
        #else
        NavigationSplitView {
            SidebarView()
        } detail: {
            DashboardView()
        }
        #endif
    }
}

/// Settings view for app configuration.
struct SettingsView: View {
    @EnvironmentObject var settings: SettingsStore
    @Environment(\.colorScheme) var colorScheme

    var body: some View {
        Form {
            Section("Appearance") {
                Toggle("Dark Mode", isOn: $settings.isDarkMode)
            }

            Section("Notifications") {
                Toggle("Enable Notifications", isOn: $settings.notificationsEnabled)
            }

            Section("Investment Plan") {
                HStack {
                    Text("Monthly Budget")
                    Spacer()
                    Text("$\(String(format: "%.0f", settings.investmentPlan.monthlyBudget))")
                        .foregroundColor(.textSecondary)
                }

                Picker("DCA Frequency", selection: $settings.investmentPlan.dcaFrequency) {
                    ForEach(DCAFrequency.allCases, id: \.self) { freq in
                        Text(freq.displayName).tag(freq)
                    }
                }

                Picker("Risk Tolerance", selection: $settings.investmentPlan.riskTolerance) {
                    ForEach(RiskTolerance.allCases, id: \.self) { risk in
                        Text(risk.displayName).tag(risk)
                    }
                }
            }

            Section("API Configuration") {
                HStack {
                    Text("Alpha Vantage Key")
                    Spacer()
                    let key = APIConfig.alphaVantageAPIKey
                    Text(key == "demo" ? "Demo (limited)" : "Configured")
                        .foregroundColor(key == "demo" ? .accentOrange : .accentGreen)
                        .font(.caption)
                }

                HStack {
                    Text("Finnhub Key")
                    Spacer()
                    let key = APIConfig.finnhubAPIKey
                    Text(key.isEmpty ? "Not configured" : "Configured")
                        .foregroundColor(key.isEmpty ? .accentRed : .accentGreen)
                        .font(.caption)
                }
            }

            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.textSecondary)
                }
            }
        }
        .navigationTitle("Settings")
    }
}

/// macOS sidebar navigation.
#if os(macOS)
struct SidebarView: View {
    var body: some View {
        List {
            NavigationLink {
                DashboardView()
            } label: {
                Label("Portfolio", systemImage: "chart.pie")
            }

            NavigationLink {
                InvestmentPlanView(portfolioItems: PersistenceService.shared.fetchPortfolioItems())
            } label: {
                Label("Invest", systemImage: "dollarsign.circle")
            }

            NavigationLink {
                SettingsView()
            } label: {
                Label("Settings", systemImage: "gear")
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("InvestmentTracker")
    }
}
#endif
