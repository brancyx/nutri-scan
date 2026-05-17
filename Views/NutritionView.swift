import SwiftUI
import UIKit

import Foundation

struct PickerRequest: Identifiable {
    let id = UUID()
    let sourceType: UIImagePickerController.SourceType
}

struct IdentifiableImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct NutritionView: View {
    @StateObject private var viewModel = NutritionViewModel()
    @State private var isAnalyzing = false

    @State private var pickerRequest: PickerRequest?
    @State private var pendingConfirmationImage: IdentifiableImage?
    @State private var pendingResult: FoodResult?
    @State private var entryToEdit: FoodEntry?
    @State private var isShowingFoodSearch = false
    @State private var viewDate: Date = Date()

#if targetEnvironment(simulator)
    @State private var isMockMode = true
#else
    @State private var isMockMode = false
#endif

    let apiKey = Bundle.main.object(forInfoDictionaryKey: "GEMINI_API_KEY") as? String ?? ""

    var dailyTotals: (cals: Int, protein: Int, carbs: Int, fat: Int, sugar: Int, sodium: Int) {
        let cal = Calendar.current
        let start = cal.startOfDay(for: viewDate)
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        let today = viewModel.entries.filter { $0.timestamp >= start && $0.timestamp < end }
        return (
            today.reduce(0) { $0 + $1.calories },
            today.reduce(0) { $0 + $1.protein },
            today.reduce(0) { $0 + $1.carbs },
            today.reduce(0) { $0 + $1.fat },
            today.reduce(0) { $0 + $1.sugar },
            today.reduce(0) { $0 + $1.sodium }
        )
    }

    var entriesForDay: [FoodEntry] {
        let cal = Calendar.current
        let start = cal.startOfDay(for: viewDate)
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        return viewModel.entries.filter { $0.timestamp >= start && $0.timestamp < end }
    }

    var recentDates: [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let days = 60
        return (0..<days).compactMap { cal.date(byAdding: .day, value: -((days - 1) - $0), to: today) }
    }

    func isSameDay(_ a: Date, _ b: Date) -> Bool {
        Calendar.current.isDate(a, inSameDayAs: b)
    }

    func dateId(_ d: Date) -> String {
        String(Int(d.timeIntervalSince1970))
    }

    func weekdayLabel(for date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated))
    }

    func dayLabel(for date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day())
    }

    func selectCatalogItem(_ item: FoodCatalogItem) {
        pendingResult = item.foodResult
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ScrollViewReader { proxy in
                        ScrollView(.horizontal, showsIndicators: false) {
                            LazyHStack(spacing: 8) {
                                ForEach(recentDates, id: \.self) { d in
                                    let selected = isSameDay(d, viewDate)
                                    VStack(spacing: 2) {
                                        Text(weekdayLabel(for: d))
                                            .font(.caption2)
                                            .fontWeight(.semibold)
                                        Text(dayLabel(for: d))
                                            .font(.caption)
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .foregroundColor(selected ? .white : .primary)
                                    .background(Capsule().fill(selected ? Color.accentColor : Color(.systemBackground)))
                                    .overlay(
                                        Capsule().stroke(selected ? Color.accentColor : Color(.systemGray4), lineWidth: 1)
                                    )
                                    .id(dateId(d))
                                    .onTapGesture { viewDate = d }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .background(Color(.secondarySystemBackground))
                        .onAppear {
                            proxy.scrollTo(dateId(Calendar.current.startOfDay(for: Date())), anchor: .trailing)
                        }
                    }
                }
                .listRowBackground(Color(.secondarySystemBackground))

                Section("Daily Totals") {
                    HStack(spacing: 15) {
                        StatView(label: "Cals", value: dailyTotals.cals, color: .orange)
                        StatView(label: "Prot", value: dailyTotals.protein, color: .red)
                        StatView(label: "Carb", value: dailyTotals.carbs, color: .blue)
                        StatView(label: "Fat", value: dailyTotals.fat, color: .yellow)
                    }
                    .padding(.vertical, 10)
                    HStack(spacing: 15) {
                        StatView(label: "Sugar", value: dailyTotals.sugar, color: .pink)
                        StatView(label: "Sodium", value: dailyTotals.sodium, color: .cyan)
                    }
                }

                Section("Entries") {
                    if isAnalyzing || viewModel.isLoading {
                        HStack {
                            Spacer()
                            ProgressView("Analyzing food...")
                            Spacer()
                        }
                    }

                    if entriesForDay.isEmpty && !(isAnalyzing || viewModel.isLoading) {
                        Text("No entries for this day.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(entriesForDay) { entry in
                            VStack(alignment: .leading) {
                                Text(entry.name)
                                    .font(.headline)
                                Text("\(entry.calories) kcal • P: \(entry.protein)g • C: \(entry.carbs)g • F: \(entry.fat)g • Sug: \(entry.sugar)g • Na: \(entry.sodium)mg")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { entryToEdit = entry }
                        }
                        .onDelete(perform: deleteEntryForDay)
                    }
                }
            }
            .navigationTitle("NutriScan")
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    if isMockMode {
                        Button(action: { analyzeImage(UIImage()) }) {
                            Label("Mock Scan", systemImage: "testtube.2")
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .foregroundColor(.white)
                                .background(Capsule().fill(Color.purple))
                                .contentShape(Capsule())
                        }
                    }

                    Menu {
                        Button(action: {
                            isShowingFoodSearch = true
                        }) {
                            Label("Search Food", systemImage: "magnifyingglass")
                        }

                        Button(action: {
                            pickerRequest = PickerRequest(sourceType: .camera)
                        }) {
                            Label("Take Photo", systemImage: "camera")
                        }

                        Button(action: {
                            pickerRequest = PickerRequest(sourceType: .photoLibrary)
                        }) {
                            Label("Choose from Library", systemImage: "photo.on.rectangle")
                        }
                    } label: {
                        Label {
                            Text("Log Meal")
                                .fontWeight(.semibold)
                        } icon: {
                            Image(systemName: "plus.circle.fill")
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .foregroundColor(.white)
                        .background(Capsule().fill(Color.blue))
                        .contentShape(Capsule())
                    }
                    .menuIndicator(.hidden)
                }
            }
            .sheet(isPresented: $isShowingFoodSearch) {
                FoodSearchView(viewModel: viewModel) { item in
                    selectCatalogItem(item)
                }
            }
            .sheet(item: $pickerRequest) { request in
                ImagePicker(sourceType: request.sourceType) { selectedImage in
                    pickerRequest = nil
                    pendingConfirmationImage = IdentifiableImage(image: selectedImage)
                }
            }
            .sheet(item: $pendingConfirmationImage) { identifiable in
                ImageConfirmationView(image: identifiable.image) { additionalContext in
                    pendingConfirmationImage = nil
                    analyzeImage(identifiable.image, additionalContext: additionalContext)
                } onCancel: {
                    pendingConfirmationImage = nil
                }
            }
            .sheet(item: $pendingResult) { result in
                NutritionResultEditorView(
                    initialResult: result,
                    onCancel: {
                        pendingResult = nil
                    },
                    onSave: { edited, subtract, servings in
                        Task {
                            await viewModel.addEntry(from: edited, subtract: subtract, servings: servings, date: viewDate)
                            pendingResult = nil
                        }
                    }
                )
            }
            .sheet(item: $entryToEdit) { entry in
                EntryEditorView(
                    entry: entry,
                    viewModel: viewModel,
                    onSave: { updatedEntry in
                        Task {
                            await viewModel.updateEntry(updatedEntry)
                        }
                    }
                )
            }
        }
        .task {
            await viewModel.loadEntries()
        }
        .alert("Error", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func deleteEntryForDay(at offsets: IndexSet) {
        for index in offsets {
            let entry = entriesForDay[index]
            Task {
                await viewModel.deleteEntry(entry)
            }
        }
    }

    private func analyzeImage(_ uiImage: UIImage, additionalContext: String = "") {
        isAnalyzing = true

        if isMockMode {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                let mockJSON = """
                {
                    "name": "Mock Avocado Toast",
                    "calories": 350,
                    "protein": 12,
                    "carbs": 25,
                    "fat": 22,
                    "sugar": 3,
                    "sodium": 420
                }
                """
                self.handleFoodResultJSON(mockJSON)
                self.isAnalyzing = false
            }
            return
        }

        guard let imageData = uiImage.jpegData(compressionQuality: 0.1)?.base64EncodedString() else {
            isAnalyzing = false
            print("Error: No image data found for real API call")
            return
        }

        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        let contextSuffix = additionalContext.isEmpty ? "" : "\nAdditional context from user: \(additionalContext)"
        let prompt = """
        Identify the food in this image. Return ONLY a JSON object with these keys:
        "name", "calories", "protein", "carbs", "fat", "sugar", "sodium".
        Use integers for numbers.
        Units: sugar in grams (g), sodium in milligrams (mg).
        Example: {"name": "Pizza", "calories": 285, "protein": 12, "carbs": 36, "fat": 10, "sugar": 4, "sodium": 640}\(contextSuffix)
        """

        let payload: [String: Any] = [
            "contents": [[
                "parts": [
                    ["text": prompt],
                    ["inline_data": ["mime_type": "image/jpeg", "data": imageData]]
                ]
            ]]
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: payload)

        URLSession.shared.dataTask(with: request) { data, _, _ in
            DispatchQueue.main.async {
                self.isAnalyzing = false

                guard let data else { return }

                do {
                    let res = try JSONDecoder().decode(GeminiResponse.self, from: data)
                    if let rawText = res.candidates.first?.content.parts.first?.text {
                        let pattern = "\\{.*\\}"
                        let regex = try? NSRegularExpression(pattern: pattern, options: .dotMatchesLineSeparators)
                        let nsString = rawText as NSString
                        let match = regex?.firstMatch(in: rawText, options: [], range: NSRange(location: 0, length: nsString.length))

                        if let range = match?.range {
                            let jsonString = nsString.substring(with: range)
                            self.handleFoodResultJSON(jsonString)
                        }
                    }
                } catch {
                    print("JSON Error: \(error)")
                }
            }
        }.resume()
    }

    private func handleFoodResultJSON(_ jsonString: String) {
        guard let result = decodeFoodResult(jsonString) else { return }
        pendingResult = result
    }

    private func decodeFoodResult(_ jsonString: String) -> FoodResult? {
        guard let data = jsonString.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(FoodResult.self, from: data)
    }
}

// UI HELPERS
struct StatView: View {
    let label: String
    let value: Int
    let color: Color

    var body: some View {
        VStack {
            Text("\(value)")
                .font(.headline)
                .foregroundColor(color)
            Text(label)
                .font(.caption2)
                .bold()
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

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

enum Adjustment: String, CaseIterable, Identifiable {
    case add = "Add"
    case subtract = "Subtract"
    var id: Self { self }
}

struct GeminiResponse: Codable {
    let candidates: [Candidate]

    struct Candidate: Codable { let content: Content }
    struct Content: Codable { let parts: [Part] }
    struct Part: Codable { let text: String }
}

struct ImageConfirmationView: View {
    @Environment(\.dismiss) private var dismiss

    let image: UIImage
    let onConfirm: (String) -> Void
    let onCancel: () -> Void

    @State private var additionalContext: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .cornerRadius(12)
                        .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Additional context")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("Help the AI be more accurate — e.g. \"small portion\", \"Thai green curry\", \"homemade\".")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("Optional", text: $additionalContext, axis: .vertical)
                            .lineLimit(3...6)
                            .textFieldStyle(.roundedBorder)
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Confirm Image")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        onCancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Analyze") {
                        onConfirm(additionalContext.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    var sourceType: UIImagePickerController.SourceType
    var onImagePicked: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {
        if uiViewController.sourceType != sourceType {
            uiViewController.sourceType = sourceType
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker

        init(_ parent: ImagePicker) {
            self.parent = parent
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let uiImage = info[.originalImage] as? UIImage {
                parent.onImagePicked(uiImage)
            }
            picker.dismiss(animated: true)
        }
    }
}

