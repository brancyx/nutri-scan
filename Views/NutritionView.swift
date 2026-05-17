import SwiftUI
import UIKit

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
            Task {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                let mockJSON = """
                {"name": "Mock Avocado Toast", "calories": 350, "protein": 12, "carbs": 25, "fat": 22, "sugar": 3, "sodium": 420}
                """
                if let data = mockJSON.data(using: .utf8) {
                    pendingResult = try? JSONDecoder().decode(FoodResult.self, from: data)
                }
                isAnalyzing = false
            }
            return
        }

        Task {
            pendingResult = await viewModel.analyzeImage(uiImage, additionalContext: additionalContext)
            isAnalyzing = false
        }
    }
}
