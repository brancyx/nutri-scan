import Combine
import Foundation
import SwiftUI
import UIKit

@MainActor
final class NutritionViewModel: ObservableObject {
    @Published private(set) var entries: [FoodEntry] = []
    @Published private(set) var isLoading = false
    @Published private(set) var foodSearchResults: [FoodCatalogItem] = []
    @Published private(set) var isSearchingFoods = false
    @Published var errorMessage: String?
    @Published var foodSearchError: String?

    private let service: SupabaseNutritionService
    private let foodCatalogService: FoodCatalogService
    private let geminiService: GeminiService

    init(
        service: SupabaseNutritionService? = nil,
        foodCatalogService: FoodCatalogService? = nil
    ) {
        self.service = service ?? SupabaseNutritionService()
        self.foodCatalogService = foodCatalogService ?? FoodCatalogService()
        let apiKey = Bundle.main.object(forInfoDictionaryKey: "GEMINI_API_KEY") as? String ?? ""
        self.geminiService = GeminiService(apiKey: apiKey)
    }

    func analyzeImage(_ image: UIImage, additionalContext: String = "") async -> FoodResult? {
        do {
            let result = try await geminiService.analyze(image: image, additionalContext: additionalContext)
            errorMessage = nil
            return result
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func loadEntries() async {
        isLoading = true
        defer { isLoading = false }

        do {
            entries = try await service.fetchEntries()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func searchFoods(named query: String) async {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            foodSearchResults = []
            foodSearchError = nil
            isSearchingFoods = false
            return
        }

        isSearchingFoods = true
        defer { isSearchingFoods = false }

        do {
            foodSearchResults = try await foodCatalogService.searchFoods(named: trimmedQuery)
            foodSearchError = nil
        } catch {
            foodSearchResults = []
            foodSearchError = error.localizedDescription
        }
    }

    func clearFoodSearch() {
        foodSearchResults = []
        foodSearchError = nil
        isSearchingFoods = false
    }

    func addEntryToCatalog(
        name: String,
        calories: Int,
        protein: Int,
        carbs: Int,
        fat: Int,
        sugar: Int,
        sodium: Int
    ) async throws {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        try await foodCatalogService.createCatalogItem(
            name: trimmedName,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            sugar: sugar,
            sodium: sodium
        )
    }

    func addEntry(from result: FoodResult, subtract: Bool, servings: Int, date: Date = Date()) async {
        let sign = subtract ? -1 : 1
        let multiplier = sign * max(1, servings)
        let cal = Calendar.current
        let timestamp = cal.date(bySettingHour: 12, minute: 0, second: 0, of: date) ?? date
        let entry = FoodEntry(
            timestamp: timestamp,
            name: result.name,
            calories: result.calories * multiplier,
            protein: result.protein * multiplier,
            carbs: result.carbs * multiplier,
            fat: result.fat * multiplier,
            sugar: result.sugar * multiplier,
            sodium: result.sodium * multiplier
        )

        entries.insert(entry, at: 0)

        do {
            try await service.insertEntry(entry)
            errorMessage = nil
        } catch {
            entries.removeAll { $0.id == entry.id }
            errorMessage = error.localizedDescription
        }
    }

    func updateEntry(_ entry: FoodEntry) async {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        let previous = entries[index]
        entries[index] = entry

        do {
            try await service.updateEntry(entry)
            errorMessage = nil
        } catch {
            entries[index] = previous
            errorMessage = error.localizedDescription
        }
    }

    func deleteEntry(_ entry: FoodEntry) async {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        let removed = entries.remove(at: index)

        do {
            try await service.deleteEntry(id: removed.id)
            errorMessage = nil
        } catch {
            entries.insert(removed, at: index)
            errorMessage = error.localizedDescription
        }
    }
}
