import SwiftUI

struct FoodSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: NutritionViewModel
    let onSelect: (FoodCatalogItem) -> Void

    @State private var query = ""

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isSearchingFoods && viewModel.foodSearchResults.isEmpty {
                    ContentUnavailableView {
                        ProgressView("Searching foods...")
                    }
                } else if let error = viewModel.foodSearchError, viewModel.foodSearchResults.isEmpty {
                    ContentUnavailableView(
                        "Search Failed",
                        systemImage: "exclamationmark.triangle",
                        description: Text(error)
                    )
                } else if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView(
                        "Search Foods",
                        systemImage: "fork.knife",
                        description: Text("Type a food name to search your catalog.")
                    )
                } else if viewModel.foodSearchResults.isEmpty {
                    ContentUnavailableView(
                        "No Matches",
                        systemImage: "magnifyingglass",
                        description: Text("Try a different food name.")
                    )
                } else {
                    List(viewModel.foodSearchResults) { item in
                        Button {
                            onSelect(item)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)

                                if let brand = item.brand, !brand.isEmpty {
                                    Text(brand)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Text("\(item.calories) kcal • P: \(item.protein)g • C: \(item.carbs)g • F: \(item.fat)g")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("Search Food")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .searchable(text: $query, prompt: "Search by food name")
            .onChange(of: query) { _, newValue in
                Task {
                    await viewModel.searchFoods(named: newValue)
                }
            }
            .onDisappear {
                query = ""
                viewModel.clearFoodSearch()
            }
        }
    }
}
