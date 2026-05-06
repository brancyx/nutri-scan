import Foundation

struct FoodEntry: Identifiable, Equatable {
    let id: UUID
    let timestamp: Date
    var name: String
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int
    var sugar: Int
    var sodium: Int

    init(
        id: UUID = UUID(),
        timestamp: Date = Date(),
        name: String,
        calories: Int,
        protein: Int,
        carbs: Int,
        fat: Int,
        sugar: Int,
        sodium: Int
    ) {
        self.id = id
        self.timestamp = timestamp
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.sugar = sugar
        self.sodium = sodium
    }
}
