import SwiftUI

enum Adjustment: String, CaseIterable, Identifiable {
    case add = "Add"
    case subtract = "Subtract"
    var id: Self { self }
}

struct NutritionResultEditorView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft: FoodResult
    @State private var adjustment: Adjustment = .add
    @State private var servings: Int = 1

    let onCancel: () -> Void
    let onSave: (FoodResult, Bool, Int) -> Void

    init(initialResult: FoodResult, onCancel: @escaping () -> Void, onSave: @escaping (FoodResult, Bool, Int) -> Void) {
        _draft = State(initialValue: initialResult)
        self.onCancel = onCancel
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Food") {
                    TextField("Name", text: $draft.name)
                }

                Section("Nutrition") {
                    Stepper(value: $draft.calories, in: 0...5000, step: 5) {
                        HStack {
                            Text("Calories")
                            Spacer()
                            Text("\(draft.calories)")
                                .foregroundColor(.secondary)
                        }
                    }

                    Stepper(value: $draft.protein, in: 0...500, step: 1) {
                        HStack {
                            Text("Protein (g)")
                            Spacer()
                            Text("\(draft.protein)")
                                .foregroundColor(.secondary)
                        }
                    }

                    Stepper(value: $draft.carbs, in: 0...500, step: 1) {
                        HStack {
                            Text("Carbs (g)")
                            Spacer()
                            Text("\(draft.carbs)")
                                .foregroundColor(.secondary)
                        }
                    }

                    Stepper(value: $draft.fat, in: 0...500, step: 1) {
                        HStack {
                            Text("Fat (g)")
                            Spacer()
                            Text("\(draft.fat)")
                                .foregroundColor(.secondary)
                        }
                    }

                    Stepper(value: $draft.sugar, in: 0...500, step: 1) {
                        HStack {
                            Text("Sugar (g)")
                            Spacer()
                            Text("\(draft.sugar)")
                                .foregroundColor(.secondary)
                        }
                    }

                    Stepper(value: $draft.sodium, in: 0...10000, step: 10) {
                        HStack {
                            Text("Sodium (mg)")
                            Spacer()
                            Text("\(draft.sodium)")
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Section("Servings") {
                    Stepper(value: $servings, in: 1...20, step: 1) {
                        HStack {
                            Text("Servings")
                            Spacer()
                            Text("\(servings)x")
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Section("Apply As") {
                    Picker("Adjustment", selection: $adjustment) {
                        ForEach(Adjustment.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Edit Result")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(draft, adjustment == .subtract, servings)
                        dismiss()
                    }
                }
            }
        }
    }
}
