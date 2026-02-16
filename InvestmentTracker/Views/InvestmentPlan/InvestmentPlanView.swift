import SwiftUI

/// Investment plan view with DCA calculator and recommendations.
struct InvestmentPlanView: View {
    @StateObject private var viewModel = InvestmentPlanViewModel()
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss

    let portfolioItems: [PortfolioItem]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Budget Configuration
                budgetSection

                // DCA Settings
                dcaSettingsSection

                // Generate Recommendations Button
                Button {
                    #if os(iOS)
                    let generator = UIImpactFeedbackGenerator(style: .medium)
                    generator.impactOccurred()
                    #endif
                    Task {
                        await viewModel.generateRecommendations(for: portfolioItems)
                    }
                } label: {
                    HStack {
                        if viewModel.isAnalyzing {
                            ProgressView()
                                .tint(.white)
                        }
                        Text(viewModel.isAnalyzing ? "Analyzing..." : "Generate Recommendations")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentGreen)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(viewModel.isAnalyzing)

                // Top Pick
                if let topPick = viewModel.topPick {
                    topPickCard(topPick)
                }

                // All Recommendations
                if !viewModel.recommendations.isEmpty {
                    recommendationsSection
                }

                // DCA Schedule
                if !viewModel.dcaSchedule.isEmpty {
                    dcaScheduleSection
                }
            }
            .padding()
        }
        .background(Color.adaptiveBackground(colorScheme))
        .navigationTitle("Investment Plan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") { dismiss() }
            }
        }
    }

    // MARK: - Budget Section

    private var budgetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Monthly Budget")
                .font(.headline)
                .foregroundColor(Color.adaptiveText(colorScheme))

            HStack {
                Text("$")
                    .font(.title2)
                    .foregroundColor(.accentGreen)

                TextField("Amount", value: $viewModel.plan.monthlyBudget, format: .number)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .keyboardType(.decimalPad)
                    .foregroundColor(Color.adaptiveText(colorScheme))
            }

            Text("Per investment: $\(String(format: "%.2f", viewModel.amountPerInvestment))")
                .font(.caption)
                .foregroundColor(.textSecondary)
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    // MARK: - DCA Settings

    private var dcaSettingsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("DCA Settings")
                .font(.headline)
                .foregroundColor(Color.adaptiveText(colorScheme))

            // Frequency
            VStack(alignment: .leading, spacing: 8) {
                Text("Frequency")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)

                Picker("Frequency", selection: $viewModel.plan.dcaFrequency) {
                    ForEach(DCAFrequency.allCases, id: \.self) { freq in
                        Text(freq.displayName).tag(freq)
                    }
                }
                .pickerStyle(.segmented)
            }

            // Preferred Day
            VStack(alignment: .leading, spacing: 8) {
                Text("Preferred Investment Day")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)

                Picker("Day", selection: $viewModel.plan.preferredInvestDay) {
                    ForEach(InvestDay.allCases, id: \.self) { day in
                        Text(day.displayName).tag(day)
                    }
                }
                .pickerStyle(.segmented)
            }

            // Risk Tolerance
            VStack(alignment: .leading, spacing: 8) {
                Text("Risk Tolerance")
                    .font(.subheadline)
                    .foregroundColor(.textSecondary)

                Picker("Risk", selection: $viewModel.plan.riskTolerance) {
                    ForEach(RiskTolerance.allCases, id: \.self) { risk in
                        Text(risk.displayName).tag(risk)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
        .onChange(of: viewModel.plan.dcaFrequency) { _, _ in viewModel.savePlan() }
        .onChange(of: viewModel.plan.preferredInvestDay) { _, _ in viewModel.savePlan() }
        .onChange(of: viewModel.plan.riskTolerance) { _, _ in viewModel.savePlan() }
    }

    // MARK: - Top Pick Card

    private func topPickCard(_ rec: InvestmentRecommendation) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("THIS WEEK'S TOP PICK")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white.opacity(0.9))

                Spacer()

                Text(rec.sentiment.emoji)
                    .font(.title3)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(rec.ticker)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text(rec.displayName)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.7))
            }

            Text("$\(String(format: "%.0f", rec.suggestedAmount)) recommended investment")
                .font(.headline)
                .foregroundColor(.white)

            Text(rec.rationale)
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(3)

            // Confidence bar
            HStack {
                Text("Confidence")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.2))
                            .frame(height: 6)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.8))
                            .frame(width: geometry.size.width * rec.confidenceScore, height: 6)
                    }
                }
                .frame(height: 6)

                Text("\(Int(rec.confidenceScore * 100))%")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                gradient: Gradient(colors: [Color.accentGreen, Color(hex: "1A4A3A")]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(16)
        .shadow(color: Color.accentGreen.opacity(0.3), radius: 12, y: 4)
    }

    // MARK: - Recommendations

    private var recommendationsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("All Recommendations")
                .font(.headline)
                .foregroundColor(Color.adaptiveText(colorScheme))

            ForEach(viewModel.recommendations.filter { !$0.isTopPick }) { rec in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(rec.ticker)
                                .font(.system(.subheadline, design: .monospaced, weight: .bold))
                            Text(rec.sentiment.emoji)
                        }
                        Text(rec.rationale)
                            .font(.caption)
                            .foregroundColor(.textSecondary)
                            .lineLimit(2)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("$\(String(format: "%.0f", rec.suggestedAmount))")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.accentGreen)
                        Text("\(Int(rec.confidenceScore * 100))%")
                            .font(.caption2)
                            .foregroundColor(.textSecondary)
                    }
                }
                .padding(.vertical, 6)

                if rec.id != viewModel.recommendations.last?.id {
                    Divider()
                }
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }

    // MARK: - DCA Schedule

    private var dcaScheduleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Upcoming Investment Dates")
                .font(.headline)
                .foregroundColor(Color.adaptiveText(colorScheme))

            ForEach(viewModel.dcaSchedule) { entry in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "calendar")
                            .foregroundColor(.accentGreen)
                        Text(entry.date, style: .date)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Spacer()
                        Text("$\(String(format: "%.2f", entry.totalAmount))")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.accentGreen)
                    }

                    ForEach(entry.allocations) { alloc in
                        HStack {
                            Text(alloc.ticker)
                                .font(.caption)
                                .fontWeight(.medium)
                            Spacer()
                            Text("$\(String(format: "%.2f", alloc.amount))")
                                .font(.caption)
                                .foregroundColor(.textSecondary)
                            Text("(\(String(format: "%.0f%%", alloc.percentage)))")
                                .font(.caption2)
                                .foregroundColor(.textSecondary)
                        }
                        .padding(.leading, 24)
                    }
                }
                .padding(.vertical, 8)

                if entry.id != viewModel.dcaSchedule.last?.id {
                    Divider()
                }
            }
        }
        .padding()
        .background(Color.adaptiveCard(colorScheme))
        .cornerRadius(12)
    }
}
