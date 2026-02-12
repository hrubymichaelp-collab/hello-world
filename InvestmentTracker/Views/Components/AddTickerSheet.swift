import SwiftUI

/// Sheet for adding a new ticker to the portfolio.
struct AddTickerSheet: View {
    @StateObject private var viewModel = AddTickerViewModel()
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dismiss) var dismiss

    let existingTickers: [String]
    let onAdd: (PortfolioItem) -> Void

    var body: some View {
        NavigationStack {
            Form {
                // Search Section
                Section {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.textSecondary)
                        TextField("Search ticker or name", text: $viewModel.searchText)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .onChange(of: viewModel.searchText) { _, _ in
                                viewModel.onSearchTextChanged()
                            }

                        if viewModel.isSearching {
                            ProgressView()
                        }
                    }
                } header: {
                    Text("Ticker Symbol")
                }

                // Search Results
                if !viewModel.searchResults.isEmpty {
                    Section("Suggestions") {
                        ForEach(viewModel.searchResults) { result in
                            Button {
                                viewModel.selectResult(result)
                                #if os(iOS)
                                let generator = UISelectionFeedbackGenerator()
                                generator.selectionChanged()
                                #endif
                            } label: {
                                HStack {
                                    Image(systemName: result.assetType.iconName)
                                        .foregroundColor(.accentGreen)
                                        .frame(width: 24)

                                    VStack(alignment: .leading) {
                                        Text(result.symbol)
                                            .font(.headline)
                                            .foregroundColor(Color.adaptiveText(colorScheme))
                                        Text(result.name)
                                            .font(.caption)
                                            .foregroundColor(.textSecondary)
                                    }

                                    Spacer()

                                    if let exchange = result.exchange {
                                        Text(exchange)
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.creamDark)
                                            .cornerRadius(4)
                                    }
                                }
                            }
                        }
                    }
                }

                // Asset Configuration
                Section("Configuration") {
                    Picker("Asset Type", selection: $viewModel.selectedAssetType) {
                        ForEach(AssetType.allCases) { type in
                            Label(type.displayName, systemImage: type.iconName).tag(type)
                        }
                    }

                    if viewModel.selectedAssetType != .crypto {
                        HStack {
                            Text("Exchange")
                            Spacer()
                            TextField("US", text: $viewModel.exchange)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                        }
                    }
                }

                // Holdings (Optional)
                Section {
                    HStack {
                        Text("Quantity")
                        Spacer()
                        TextField("0", value: $viewModel.quantity, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                            .frame(width: 100)
                    }

                    HStack {
                        Text("Avg Buy Price")
                        Spacer()
                        HStack {
                            Text("$")
                            TextField("0", value: $viewModel.avgBuyPrice, format: .number)
                                .multilineTextAlignment(.trailing)
                                .keyboardType(.decimalPad)
                                .frame(width: 80)
                        }
                    }
                } header: {
                    Text("Holdings (Optional)")
                } footer: {
                    Text("You can add holdings later.")
                }

                // Target Allocation
                Section("Target Allocation") {
                    VStack(alignment: .leading) {
                        HStack {
                            Text("Target")
                            Spacer()
                            Text("\(String(format: "%.0f", viewModel.targetAllocation * 100))%")
                                .foregroundColor(.accentGreen)
                                .fontWeight(.semibold)
                        }
                        Slider(value: $viewModel.targetAllocation, in: 0...0.5, step: 0.01)
                            .tint(.accentGreen)
                    }
                }

                // Validation Error
                if let error = viewModel.validationError {
                    Section {
                        Label(error, systemImage: "exclamationmark.circle.fill")
                            .foregroundColor(.accentRed)
                            .font(.subheadline)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.adaptiveBackground(colorScheme))
            .navigationTitle("Add Ticker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        if let item = viewModel.addTicker(existingTickers: existingTickers) {
                            onAdd(item)
                            dismiss()
                        }
                    }
                    .fontWeight(.semibold)
                    .foregroundColor(.accentGreen)
                }
            }
        }
    }
}
