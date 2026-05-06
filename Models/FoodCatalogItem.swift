import Foundation

struct FoodCatalogItem: Identifiable, Equatable {
    let id: UUID
    var name: String
    var calories: Int
    var protein: Int
    var carbs: Int
    var fat: Int
    var sugar: Int
    var sodium: Int
    var brand: String?

    init(
        id: UUID = UUID(),
        name: String,
        calories: Int,
        protein: Int,
        carbs: Int,
        fat: Int,
        sugar: Int,
        sodium: Int,
        brand: String? = nil
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.sugar = sugar
        self.sodium = sodium
        self.brand = brand
    }

    var foodResult: FoodResult {
        FoodResult(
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
