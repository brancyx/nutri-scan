import Foundation

struct FoodResult: Decodable, Identifiable {
    let id: UUID
    var name: String
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int
    var sugar: Int
    var sodium: Int

    enum CodingKeys: String, CodingKey {
        case name, calories, protein, carbs, fat, sugar, sodium
    }

    init(id: UUID = UUID(), name: String, calories: Int, protein: Int, carbs: Int, fat: Int, sugar: Int, sodium: Int) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.sugar = sugar
        self.sodium = sodium
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.id = UUID()
        self.name = try container.decode(String.self, forKey: .name)
        self.calories = try container.decode(Int.self, forKey: .calories)
        self.protein = try container.decode(Int.self, forKey: .protein)
        self.carbs = try container.decode(Int.self, forKey: .carbs)
        self.fat = try container.decode(Int.self, forKey: .fat)
        self.sugar = try container.decodeIfPresent(Int.self, forKey: .sugar) ?? 0
        self.sodium = try container.decodeIfPresent(Int.self, forKey: .sodium) ?? 0
    }
}
