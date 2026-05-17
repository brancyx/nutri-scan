import SwiftUI

struct EntryEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: NutritionViewModel
    @State private var name: String
    @State private var calories: Int
    @State private var protein: Int
    @State private var carbs: Int
    @State private var fat: Int
    @State private var sugar: Int
    @State private var sodium: Int
    @State private var isSavingToCatalog = false
    @State private var catalogSaveError: String?

    let entry: FoodEntry
    let onSave: (FoodEntry) -> Void

    init(
        entry: FoodEntry,
        viewModel: NutritionViewModel,
        onSave: @escaping (FoodEntry) -> Void
    ) {
        self.entry = entry
        self.viewModel = viewModel
        self.onSave = onSave
        _name = State(initialValue: entry.name)
        _calories = State(initialValue: entry.calories)
        _protein = State(initialValue: entry.protein)
        _carbs = State(initialValue: entry.carbs)
        _fat = State(initialValue: entry.fat)
        _sugar = State(initialValue: entry.sugar)
        _sodium = State(initialValue: entry.sodium)
    }

    private var normalizedName: String {
        let editedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !editedName.isEmpty {
            return editedName
        }
        return entry.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var draftEntry: FoodEntry {
        FoodEntry(
            id: entry.id,
            timestamp: entry.timestamp,
            name: normalizedName,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            sugar: sugar,
            sodium: sodium
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Food") {
                    TextField("Name", text: $name)
                }
                Section("Nutrition") {
                    Stepper(value: $calories, in: -5000...5000, step: 5) {
                        HStack { Text("Calories"); Spacer(); Text("\(calories)").foregroundColor(.secondary) }
                    }
                    Stepper(value: $protein, in: -1000...1000, step: 1) {
                        HStack { Text("Protein (g)"); Spacer(); Text("\(protein)").foregroundColor(.secondary) }
                    }
                    Stepper(value: $carbs, in: -1000...1000, step: 1) {
                        HStack { Text("Carbs (g)"); Spacer(); Text("\(carbs)").foregroundColor(.secondary) }
                    }
                    Stepper(value: $fat, in: -1000...1000, step: 1) {
                        HStack { Text("Fat (g)"); Spacer(); Text("\(fat)").foregroundColor(.secondary) }
                    }
                    Stepper(value: $sugar, in: -1000...1000, step: 1) {
                        HStack { Text("Sugar (g)"); Spacer(); Text("\(sugar)").foregroundColor(.secondary) }
                    }
                    Stepper(value: $sodium, in: -200000...200000, step: 10) {
                        HStack { Text("Sodium (mg)"); Spacer(); Text("\(sodium)").foregroundColor(.secondary) }
                    }
                }
                Section("Catalog") {
                    Button {
                        let finalName = normalizedName
                        let finalCalories = calories
                        let finalProtein = protein
                        let finalCarbs = carbs
                        let finalFat = fat
                        let finalSugar = sugar
                        let finalSodium = sodium

                        isSavingToCatalog = true
                        catalogSaveError = nil

                        Task {
                            do {
                                try await viewModel.addEntryToCatalog(
                                    name: finalName,
                                    calories: finalCalories,
                                    protein: finalProtein,
                                    carbs: finalCarbs,
                                    fat: finalFat,
                                    sugar: finalSugar,
                                    sodium: finalSodium
                                )
                                isSavingToCatalog = false
                                dismiss()
                            } catch {
                                catalogSaveError = error.localizedDescription
                                isSavingToCatalog = false
                            }
                        }
                    } label: {
                        if isSavingToCatalog {
                            HStack {
                                Spacer()
                                ProgressView("Adding to Catalog...")
                                Spacer()
                            }
                        } else {
                            Text("Add to Catalog")
                        }
                    }
                    .disabled(isSavingToCatalog)
                }
            }
            .navigationTitle("Edit Entry")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(draftEntry)
                        dismiss()
                    }
                }
            }
            .alert("Add to Catalog Failed", isPresented: Binding(
                get: { catalogSaveError != nil },
                set: { if !$0 { catalogSaveError = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(catalogSaveError ?? "")
            }
        }
    }
}
