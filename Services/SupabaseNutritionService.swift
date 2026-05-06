import Foundation
import Supabase

struct FoodEntryRow: Codable {
    let id: UUID
    let timestamp: Date
    let name: String
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
    let sugar: Int
    let sodium: Int

    init(entry: FoodEntry) {
        id = entry.id
        timestamp = entry.timestamp
        name = entry.name
        calories = entry.calories
        protein = entry.protein
        carbs = entry.carbs
        fat = entry.fat
        sugar = entry.sugar
        sodium = entry.sodium
    }

    var entry: FoodEntry {
        FoodEntry(
            id: id,
            timestamp: timestamp,
            name: name,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            sugar: sugar,
            sodium: sodium
        )
    }
}

enum SupabaseNutritionServiceError: LocalizedError {
    case missingConfiguration

    var errorDescription: String? {
        switch self {
        case .missingConfiguration:
            return "Configure SUPABASE_URL and SUPABASE_ANON_KEY before using cloud sync."
        }
    }
}

final class SupabaseNutritionService {
    private let client: SupabaseClient?

    init() {
        if let url = SupabaseConfig.url, SupabaseConfig.isConfigured {
            client = SupabaseClient(supabaseURL: url, supabaseKey: SupabaseConfig.anonKey)
        } else {
            client = nil
        }
    }

    private func requireClient() throws -> SupabaseClient {
        guard let client else {
            throw SupabaseNutritionServiceError.missingConfiguration
        }
        return client
    }

    func fetchEntries() async throws -> [FoodEntry] {
        let client = try requireClient()
        let rows: [FoodEntryRow] = try await client
            .from("food_entries")
            .select()
            .order("timestamp", ascending: false)
            .execute()
            .value
        return rows.map(\.entry)
    }

    func insertEntry(_ entry: FoodEntry) async throws {
        let client = try requireClient()
        try await client
            .from("food_entries")
            .insert(FoodEntryRow(entry: entry))
            .execute()
    }

    func updateEntry(_ entry: FoodEntry) async throws {
        let client = try requireClient()
        try await client
            .from("food_entries")
            .update(FoodEntryRow(entry: entry))
            .eq("id", value: entry.id.uuidString)
            .execute()
    }

    func deleteEntry(id: UUID) async throws {
        let client = try requireClient()
        try await client
            .from("food_entries")
            .delete()
            .eq("id", value: id.uuidString)
            .execute()
    }
}
