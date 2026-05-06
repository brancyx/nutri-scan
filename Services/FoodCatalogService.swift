import Foundation
import Supabase

private struct FoodCatalogRow: Codable {
    let id: UUID
    let name: String
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
    let sugar: Int
    let sodium: Int
    let brand: String?

    var item: FoodCatalogItem {
        FoodCatalogItem(
            id: id,
            name: name,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            sugar: sugar,
            sodium: sodium,
            brand: brand
        )
    }
}

private struct FoodCatalogInsertRow: Encodable {
    let name: String
    let calories: Int
    let protein: Int
    let carbs: Int
    let fat: Int
    let sugar: Int
    let sodium: Int
    let brand: String?
}

private enum FoodCatalogServiceError: LocalizedError {
    case invalidEntry(String)
    case insertFailed(String)

    var errorDescription: String? {
        switch self {
        case let .invalidEntry(message), let .insertFailed(message):
            return message
        }
    }
}

final class FoodCatalogService {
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

    private func requireCatalogInsertConfiguration() throws -> (url: URL, anonKey: String) {
        guard SupabaseConfig.isConfigured, let baseURL = SupabaseConfig.url else {
            throw SupabaseNutritionServiceError.missingConfiguration
        }
        return (baseURL.appending(path: "rest/v1/food_catalog"), SupabaseConfig.anonKey)
    }

    func searchFoods(named query: String) async throws -> [FoodCatalogItem] {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return [] }

        let client = try requireClient()
        let escapedQuery = trimmedQuery
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "_", with: "\\_")
        let pattern = "%\(escapedQuery)%"

        let rows: [FoodCatalogRow] = try await client
            .from("food_catalog")
            .select()
            .ilike("name", pattern: pattern)
            .order("name", ascending: true)
            .limit(25)
            .execute()
            .value

        return rows.map(\.item)
    }

    func createCatalogItem(
        name: String,
        calories: Int,
        protein: Int,
        carbs: Int,
        fat: Int,
        sugar: Int,
        sodium: Int,
        brand: String? = nil
    ) async throws {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw FoodCatalogServiceError.invalidEntry("Food name cannot be empty.")
        }

        let configuration = try requireCatalogInsertConfiguration()
        let payload = FoodCatalogInsertRow(
            name: trimmedName,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            sugar: sugar,
            sodium: sodium,
            brand: brand
        )
        let body = try JSONEncoder().encode(payload)

        var request = URLRequest(url: configuration.url)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        request.setValue(configuration.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(configuration.anonKey)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw FoodCatalogServiceError.insertFailed("Catalog insert failed.")
        }

        guard 200..<300 ~= httpResponse.statusCode else {
            let message = String(data: data, encoding: .utf8)
                .flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
                ?? "Catalog insert failed with status \(httpResponse.statusCode)."
            throw FoodCatalogServiceError.insertFailed(message)
        }
    }
}
