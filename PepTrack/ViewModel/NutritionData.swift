//
//  NutritionData.swift
//  PepTrack
//
//  Created by UCSC on 1/31/26.
//

import Combine
import FirebaseAuth
import FirebaseFirestore
import SwiftUI

/// Structure to store logged food items
struct LoggedFood: Identifiable, Codable {
    let id: UUID
    let food: Food
    let timestamp: Date

    init(food: Food) {
        id = UUID()
        self.food = food
        timestamp = Date()
    }
}

/// Structure to store food with serving size
struct FoodWithServings: Identifiable, Codable {
    let id: UUID
    let food: Food
    var servings: Double

    init(food: Food, servings: Double = 1.0) {
        id = UUID()
        self.food = food
        self.servings = servings
    }
}

/// Structure to store a meal (group of foods)
struct Meal: Identifiable, Codable {
    let id: UUID
    var name: String
    var foodsWithServings: [FoodWithServings]

    init(id: UUID = UUID(), name: String, foodsWithServings: [FoodWithServings] = []) {
        self.id = id
        self.name = name
        self.foodsWithServings = foodsWithServings
    }

    /// Calculate total nutrition for the meal
    var totalCalories: Double {
        foodsWithServings.reduce(0) { total, item in
            let baseAmount = item.food.foodNutrients?.first(where: {
                $0.name?.lowercased().contains("energy") ?? false ||
                    $0.name?.lowercased().contains("calories") ?? false
            })?.amount ?? 0
            return total + (baseAmount * item.servings)
        }
    }

    var totalProtein: Double {
        foodsWithServings.reduce(0) { total, item in
            let baseAmount = item.food.foodNutrients?.first(where: {
                $0.name?.lowercased().contains("protein") ?? false
            })?.amount ?? 0
            return total + (baseAmount * item.servings)
        }
    }

    var totalCarbs: Double {
        foodsWithServings.reduce(0) { total, item in
            let baseAmount = item.food.foodNutrients?.first(where: {
                $0.name?.lowercased().contains("carbohydrate") ?? false
            })?.amount ?? 0
            return total + (baseAmount * item.servings)
        }
    }

    var totalFat: Double {
        foodsWithServings.reduce(0) { total, item in
            let baseAmount = item.food.foodNutrients?.first(where: {
                $0.name?.lowercased().contains("total lipid") ?? false
            })?.amount ?? 0
            return total + (baseAmount * item.servings)
        }
    }
}

class NutritionData: ObservableObject {
    @Published var calories: Double = 0.0
    @Published var carbohydrates: Double = 0.0
    @Published var fat: Double = 0.0
    @Published var protein: Double = 0.0

    @Published var calorieGoal: Double = 2000
    @Published var carbGoal: Double = 250
    @Published var fatGoal: Double = 70
    @Published var proteinGoal: Double = 120

    @Published var foodHistory: [LoggedFood] = []
    @Published var meals: [Meal] = []
    @Published var customFoods: [CustomFood] = []

    @Published private(set) var hasCustomGoalTargets: Bool = false
    @Published var shouldPromptForNewGoal: Bool = false

    // Water tracking
    @Published var waterOz: Double = 0
    @Published var waterGoal: Double = 64

    // Past daily totals for accurate Week/Month graphs
    @Published var pastTotals: [String: PastDayTotals] = [:]

    private var cancellables = Set<AnyCancellable>()
    private var authListenerHandle: AuthStateDidChangeListenerHandle?

    private var suppressAutosave: Bool = false

    private var db: Firestore {
        Firestore.firestore()
    }

    private var uid: String? {
        Auth.auth().currentUser?.uid
    }

    init() {
        Publishers.CombineLatest4($calories, $carbohydrates, $fat, $protein)
            .dropFirst()
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak self] _, _, _, _ in
                guard let self else { return }
                guard suppressAutosave == false else { return }

                Task {
                    await self.saveDailyTotalsForToday()
                }
            }
            .store(in: &cancellables)

        $waterOz
            .dropFirst()
            .debounce(for: .milliseconds(300), scheduler: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                guard suppressAutosave == false else { return }
                Task { await self.saveDailyTotalsForToday() }
            }
            .store(in: &cancellables)

        // Keep NutritionData in sync with the currently signed-in Firebase user
        authListenerHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }

            Task {
                if user == nil {
                    await MainActor.run {
                        self.suppressAutosave = true

                        self.calories = 0.0
                        self.carbohydrates = 0.0
                        self.fat = 0.0
                        self.protein = 0.0

                        self.foodHistory = []
                        self.meals = []
                        self.customFoods = []

                        self.calorieGoal = 2000
                        self.proteinGoal = 120
                        self.carbGoal = 250
                        self.fatGoal = 70
                        self.hasCustomGoalTargets = false

                        self.shouldPromptForNewGoal = false
                        self.waterOz = 0
                        self.waterGoal = 64
                        self.pastTotals = [:]

                        self.suppressAutosave = false
                    }
                } else {
                    await self.loadDailyTotalsForCurrentUser()
                    await self.loadHistoryForCurrentUser()
                    await self.loadGoalTargetsForCurrentUser()
                    await self.loadCustomFoodsForCurrentUser()
                    await self.loadMealsForCurrentUser()
                    await self.loadPastDailyTotals()

                    await MainActor.run {
                        self.evaluateGoalAchievementPromptFromOnboardingCache()
                        self.updateLongestStreaksIfNeeded()
                    }
                }
            }
        }
    }

    deinit {
        if let authListenerHandle {
            Auth.auth().removeStateDidChangeListener(authListenerHandle)
        }
    }

    private func onboardingDataKey(for uid: String) -> String {
        "onboardingData.\(uid)"
    }

    private func goalAchievementPromptKey(for uid: String) -> String {
        "goalAchievementPrompt.\(uid)"
    }

    @MainActor
    func evaluateGoalAchievementPromptFromOnboardingCache() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let json = UserDefaults.standard.string(forKey: onboardingDataKey(for: uid)) ?? ""
        guard !json.isEmpty, let data = json.data(using: .utf8) else { return }
        guard let onboarding = try? JSONDecoder().decode(OnboardingData.self, from: data) else { return }

        guard let current = onboarding.currentWeight,
              let goal = onboarding.goalWeight
        else {
            return
        }

        let achieved: Bool = switch onboarding.goal {
        case .gainWeight:
            current >= goal
        case .loseWeight:
            current <= goal
        case .maintainWeight:
            false
        }

        guard achieved else { return }

        let signature = "\(onboarding.goal.rawValue)|\(goal)|\(onboarding.weightUnit?.rawValue ?? "")"
        let alreadyPrompted = UserDefaults.standard.string(forKey: goalAchievementPromptKey(for: uid)) ?? ""
        guard alreadyPrompted != signature else { return }

        UserDefaults.standard.set(signature, forKey: goalAchievementPromptKey(for: uid))
        shouldPromptForNewGoal = true
    }

    @MainActor
    func acknowledgeGoalAchievementPrompt() {
        shouldPromptForNewGoal = false
    }

    @MainActor
    func applyMacroTargets(for goal: PrimaryGoal) {
        if hasCustomGoalTargets { return }

        switch goal {
        case .maintainWeight:
            calorieGoal = 2000
            proteinGoal = 120
            carbGoal = 250
            fatGoal = 70

        case .loseWeight:
            calorieGoal = 1700
            proteinGoal = 130
            carbGoal = 200
            fatGoal = 60

        case .gainWeight:
            calorieGoal = 2300
            proteinGoal = 130
            carbGoal = 300
            fatGoal = 80
        }
    }

    private func goalsDefaultsKey(for uid: String) -> String {
        "PepTrack.Goals.\(uid)"
    }

    private func saveGoalTargetsToLocalDefaults() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let payload: [String: Any] = [
            "calorieGoal": calorieGoal,
            "proteinGoal": proteinGoal,
            "carbGoal": carbGoal,
            "fatGoal": fatGoal,
            "waterGoal": waterGoal,
        ]

        UserDefaults.standard.set(payload, forKey: goalsDefaultsKey(for: uid))
    }

    private func loadGoalTargetsFromLocalDefaults() -> Bool {
        guard let uid = Auth.auth().currentUser?.uid else { return false }
        guard let payload = UserDefaults.standard.dictionary(forKey: goalsDefaultsKey(for: uid)) else {
            return false
        }

        func readDouble(_ key: String) -> Double? {
            if let v = payload[key] as? Double { return v }
            if let v = payload[key] as? Int { return Double(v) }
            if let v = payload[key] as? NSNumber { return v.doubleValue }
            if let v = payload[key] as? String, let d = Double(v) { return d }
            return nil
        }

        let cal = readDouble("calorieGoal")
        let pro = readDouble("proteinGoal")
        let carb = readDouble("carbGoal")
        let fat = readDouble("fatGoal")

        if cal == nil, pro == nil, carb == nil, fat == nil {
            return false
        }

        if let cal { calorieGoal = cal }
        if let pro { proteinGoal = pro }
        if let carb { carbGoal = carb }
        if let fat { fatGoal = fat }
        if let wg = readDouble("waterGoal") { waterGoal = wg }

        hasCustomGoalTargets = true
        return true
    }

    func loadGoalTargetsForCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        func readDouble(_ dict: [String: Any], _ key: String) -> Double? {
            if let v = dict[key] as? Double { return v }
            if let v = dict[key] as? Int { return Double(v) }
            if let v = dict[key] as? Int64 { return Double(v) }
            if let v = dict[key] as? NSNumber { return v.doubleValue }
            if let v = dict[key] as? String, let d = Double(v) { return d }
            return nil
        }

        do {
            let doc = try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("settings")
                .document("goals")
                .getDocument()

            if let data = doc.data() {
                let cal = readDouble(data, "calorieGoal")
                let pro = readDouble(data, "proteinGoal")
                let carb = readDouble(data, "carbGoal")
                let fat = readDouble(data, "fatGoal")
                let wg = readDouble(data, "waterGoal")

                await MainActor.run {
                    if let cal { self.calorieGoal = cal }
                    if let pro { self.proteinGoal = pro }
                    if let carb { self.carbGoal = carb }
                    if let fat { self.fatGoal = fat }
                    if let wg { self.waterGoal = wg }

                    if cal != nil || pro != nil || carb != nil || fat != nil {
                        self.hasCustomGoalTargets = true
                    }
                }

                await MainActor.run {
                    self.saveGoalTargetsToLocalDefaults()
                }
                return
            }
        } catch {
            print("DEBUG: Failed to load goal targets with error \(error.localizedDescription)")
        }

        await MainActor.run {
            _ = self.loadGoalTargetsFromLocalDefaults()
        }
    }

    func saveGoalTargetsForCurrentUser() async {
        await MainActor.run {
            self.hasCustomGoalTargets = true
            self.saveGoalTargetsToLocalDefaults()
        }

        guard let uid = Auth.auth().currentUser?.uid else { return }

        let data: [String: Any] = [
            "calorieGoal": calorieGoal,
            "proteinGoal": proteinGoal,
            "carbGoal": carbGoal,
            "fatGoal": fatGoal,
            "waterGoal": waterGoal,
            "updatedAt": Timestamp(date: Date()),
        ]

        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("settings")
                .document("goals")
                .setData(data, merge: true)
        } catch {
            print("DEBUG: Failed to save goal targets with error \(error.localizedDescription)")
        }
    }

    /// Resets today's macro totals to zero and removes today's food log entries
    /// from both in-memory history and Firestore, so progress graphs and streaks
    /// reflect the state as if no food was logged today. Previous days are untouched.
    func resetTodayTotals(saveToFirestore: Bool = true) {
        suppressAutosave = true

        calories = 0.0
        carbohydrates = 0.0
        fat = 0.0
        protein = 0.0

        suppressAutosave = false

        // Pull out today's entries before removing them so we can delete from Firestore
        let calendar = Calendar.current
        let todayEntries = foodHistory.filter { calendar.isDateInToday($0.timestamp) }

        // Remove today's entries from the in-memory array (keeps previous days intact)
        foodHistory.removeAll { calendar.isDateInToday($0.timestamp) }

        if saveToFirestore {
            Task {
                await saveDailyTotalsForToday()
                for entry in todayEntries {
                    await deleteFoodHistoryEntry(entry)
                }
            }
        }
    }

    private func deleteFoodHistoryEntry(_ loggedFood: LoggedFood) async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("foodHistory")
                .document(loggedFood.id.uuidString)
                .delete()
        } catch {
            print("DEBUG: Failed to delete food history entry with error \(error.localizedDescription)")
        }
    }

    func reset(saveToFirestore: Bool = true) {
        suppressAutosave = true

        calories = 0.0
        carbohydrates = 0.0
        fat = 0.0
        protein = 0.0

        suppressAutosave = false

        if saveToFirestore {
            Task { await saveDailyTotalsForToday() }
        }
    }

    func addToHistory(food: Food) {
        let loggedFood = LoggedFood(food: food)
        foodHistory.insert(loggedFood, at: 0)

        if foodHistory.count > 20 {
            foodHistory = Array(foodHistory.prefix(20))
        }

        Task {
            await saveLoggedFood(loggedFood)
            await saveDailyTotalsForToday()
        }
    }

    func clearHistory() {
        foodHistory = []
    }

    func loadHistoryForCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid else {
            await MainActor.run { self.foodHistory = [] }
            return
        }

        do {
            let snapshot = try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("foodHistory")
                .order(by: "timestamp", descending: true)
                .limit(to: 20)
                .getDocuments()

            let items: [LoggedFood] = snapshot.documents.compactMap { doc -> LoggedFood? in
                let data = doc.data()

                guard
                    let ts = (data["timestamp"] as? Timestamp)?.dateValue(),
                    let idString = data["id"] as? String,
                    let uuid = UUID(uuidString: idString),
                    let foodData = data["foodData"] as? Data,
                    let food = try? JSONDecoder().decode(Food.self, from: foodData)
                else {
                    return nil
                }

                return LoggedFood(id: uuid, food: food, timestamp: ts)
            }

            await MainActor.run { self.foodHistory = items }
        } catch {
            print("DEBUG: Failed to load food history with error \(error.localizedDescription)")
        }
    }

    func loadDailyTotalsForCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid else {
            await MainActor.run {
                self.suppressAutosave = true
                self.calories = 0.0
                self.carbohydrates = 0.0
                self.fat = 0.0
                self.protein = 0.0
                self.suppressAutosave = false
            }
            return
        }

        do {
            let doc = try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("dailyTotals")
                .document(todayKey())
                .getDocument()

            guard let data = doc.data() else {
                await MainActor.run {
                    self.suppressAutosave = true
                    self.calories = 0.0
                    self.carbohydrates = 0.0
                    self.fat = 0.0
                    self.protein = 0.0
                    self.suppressAutosave = false
                }
                return
            }

            let cals = data["calories"] as? Double ?? 0.0
            let carbs = data["carbohydrates"] as? Double ?? 0.0
            let fat = data["fat"] as? Double ?? 0.0
            let protein = data["protein"] as? Double ?? 0.0
            let water: Double = {
                if let v = data["waterOz"] as? Double { return v }
                if let v = data["waterOz"] as? Int { return Double(v) }
                if let g = data["waterGlasses"] as? Int { return Double(g) * 8 }
                return 0
            }()

            await MainActor.run {
                self.suppressAutosave = true
                self.calories = cals
                self.carbohydrates = carbs
                self.fat = fat
                self.protein = protein
                self.waterOz = water
                self.suppressAutosave = false
            }
        } catch {
            print("DEBUG: Failed to load daily totals with error \(error.localizedDescription)")
        }
    }

    private func saveLoggedFood(_ loggedFood: LoggedFood) async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        do {
            let foodData = try JSONEncoder().encode(loggedFood.food)

            let data: [String: Any] = [
                "id": loggedFood.id.uuidString,
                "timestamp": Timestamp(date: loggedFood.timestamp),
                "foodData": foodData,
            ]

            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("foodHistory")
                .document(loggedFood.id.uuidString)
                .setData(data)
        } catch {
            print("DEBUG: Failed to save logged food with error \(error.localizedDescription)")
        }
    }

    private func saveDailyTotalsForToday() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let data: [String: Any] = [
            "calories": calories,
            "carbohydrates": carbohydrates,
            "fat": fat,
            "protein": protein,
            "waterOz": waterOz,
            "updatedAt": Timestamp(date: Date()),
        ]

        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("dailyTotals")
                .document(todayKey())
                .setData(data, merge: true)
        } catch {
            print("DEBUG: Failed to save daily totals with error \(error.localizedDescription)")
        }
    }

    private func todayKey() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    /// make sure custom foods save even when logging out and back in
    private func customFoodsRef(uid: String) -> CollectionReference {
        db.collection("users").document(uid).collection("customFoods")
    }

    func loadCustomFoodsForCurrentUser() async {
        guard let uid else {
            await MainActor.run { self.customFoods = [] }
            return
        }

        do {
            let snapshot = try await customFoodsRef(uid: uid)
                .order(by: "createdDate", descending: true)
                .getDocuments()

            let items: [CustomFood] = snapshot.documents.compactMap { doc in
                let data = doc.data()
                guard let blob = data["customFoodData"] as? Data else { return nil }
                return try? JSONDecoder().decode(CustomFood.self, from: blob)
            }

            await MainActor.run { self.customFoods = items }
        } catch {
            print("DEBUG: Failed to load custom foods with error \(error.localizedDescription)")
            await MainActor.run { self.customFoods = [] }
        }
    }

    private func saveCustomFoodToFirestore(_ customFood: CustomFood) async {
        guard let uid else { return }
        do {
            let blob = try JSONEncoder().encode(customFood)

            let data: [String: Any] = [
                "id": customFood.id.uuidString,
                "name": customFood.name,
                "createdDate": Timestamp(date: customFood.createdDate),
                "customFoodData": blob,
                "updatedAt": Timestamp(date: Date()),
            ]

            try await customFoodsRef(uid: uid)
                .document(customFood.id.uuidString)
                .setData(data, merge: true)
        } catch {
            print("DEBUG: Failed to save custom food with error \(error.localizedDescription)")
        }
    }

    private func deleteCustomFoodFromFirestore(_ customFood: CustomFood) async {
        guard let uid else { return }
        do {
            try await customFoodsRef(uid: uid)
                .document(customFood.id.uuidString)
                .delete()
        } catch {
            print("DEBUG: Failed to delete custom food with error \(error.localizedDescription)")
        }
    }

    /// make sure meals save when logging out and back in
    private func mealsRef(uid: String) -> CollectionReference {
        db.collection("users").document(uid).collection("meals")
    }

    func loadMealsForCurrentUser() async {
        guard let uid else {
            await MainActor.run { self.meals = [] }
            return
        }

        do {
            let snapshot = try await mealsRef(uid: uid)
                .order(by: "updatedAt", descending: true)
                .getDocuments()

            let items: [Meal] = snapshot.documents.compactMap { doc in
                let data = doc.data()
                guard let blob = data["mealData"] as? Data else { return nil }
                return try? JSONDecoder().decode(Meal.self, from: blob)
            }

            await MainActor.run { self.meals = items }
        } catch {
            print("DEBUG: Failed to load meals with error \(error.localizedDescription)")
            await MainActor.run { self.meals = [] }
        }
    }

    private func saveMealToFirestore(_ meal: Meal) async {
        guard let uid else { return }
        do {
            let blob = try JSONEncoder().encode(meal)

            let data: [String: Any] = [
                "id": meal.id.uuidString,
                "name": meal.name,
                "mealData": blob,
                "updatedAt": Timestamp(date: Date()),
            ]

            try await mealsRef(uid: uid)
                .document(meal.id.uuidString)
                .setData(data, merge: true)
        } catch {
            print("DEBUG: Failed to save meal with error \(error.localizedDescription)")
        }
    }

    private func deleteMealFromFirestore(_ meal: Meal) async {
        guard let uid else { return }
        do {
            try await mealsRef(uid: uid)
                .document(meal.id.uuidString)
                .delete()
        } catch {
            print("DEBUG: Failed to delete meal with error \(error.localizedDescription)")
        }
    }

    func addMeal(_ meal: Meal) {
        meals.append(meal)
        Task { await saveMealToFirestore(meal) }
    }

    func deleteMeal(_ meal: Meal) {
        meals.removeAll { $0.id == meal.id }
        Task { await deleteMealFromFirestore(meal) }
    }

    func updateMeal(_ meal: Meal, newName: String, newFoods: [FoodWithServings]) {
        if let index = meals.firstIndex(where: { $0.id == meal.id }) {
            let updated = Meal(id: meal.id, name: newName, foodsWithServings: newFoods)
            meals[index] = updated
            Task { await saveMealToFirestore(updated) }
        }
    }

    func addCustomFood(_ customFood: CustomFood) {
        customFoods.append(customFood)
        Task { await saveCustomFoodToFirestore(customFood) }
    }

    func updateCustomFood(_ customFood: CustomFood) {
        if let index = customFoods.firstIndex(where: { $0.id == customFood.id }) {
            customFoods[index] = customFood
        }
        Task { await saveCustomFoodToFirestore(customFood) }
    }

    func deleteCustomFood(_ customFood: CustomFood) {
        customFoods.removeAll { $0.id == customFood.id }
        Task { await deleteCustomFoodFromFirestore(customFood) }
    }

    // MARK: - Water Tracking

    func addWater(oz: Double) {
        waterOz = max(0, waterOz + oz)
    }

    func removeWater(oz: Double) {
        waterOz = max(0, waterOz - oz)
    }

    func setWater(oz: Double) {
        waterOz = max(0, oz)
    }

    // MARK: - Streak Records

    private func longestLoggingStreakKey(for uid: String) -> String {
        "PepTrack.LongestLoggingStreak.\(uid)"
    }

    private func longestNutritionStreakKey(for uid: String) -> String {
        "PepTrack.LongestNutritionStreak.\(uid)"
    }

    var longestLoggingStreak: Int {
        guard let uid = Auth.auth().currentUser?.uid else { return 0 }
        return UserDefaults.standard.integer(forKey: longestLoggingStreakKey(for: uid))
    }

    var longestNutritionStreak: Int {
        guard let uid = Auth.auth().currentUser?.uid else { return 0 }
        return UserDefaults.standard.integer(forKey: longestNutritionStreakKey(for: uid))
    }

    func updateLongestStreaksIfNeeded() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        let current = currentLoggingStreak
        if current > longestLoggingStreak {
            UserDefaults.standard.set(current, forKey: longestLoggingStreakKey(for: uid))
        }
        let nutrition = allMacrosStreak
        if nutrition > longestNutritionStreak {
            UserDefaults.standard.set(nutrition, forKey: longestNutritionStreakKey(for: uid))
        }
    }

    // MARK: - Past Daily Totals (for accurate Week/Month graphs)

    func loadPastDailyTotals() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let calendar = Calendar.current
        let today = Date()
        var dateKeys: [String] = []
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        // Load last 90 days
        for i in 1...90 {
            if let date = calendar.date(byAdding: .day, value: -i, to: today) {
                dateKeys.append(formatter.string(from: date))
            }
        }

        // Batch into chunks of 30 (Firestore whereIn limit)
        let chunks = stride(from: 0, to: dateKeys.count, by: 30).map {
            Array(dateKeys[$0..<min($0 + 30, dateKeys.count)])
        }

        var totals: [String: PastDayTotals] = [:]

        for chunk in chunks {
            guard !chunk.isEmpty else { continue }
            do {
                let snapshot = try await Firestore.firestore()
                    .collection("users")
                    .document(uid)
                    .collection("dailyTotals")
                    .whereField(FieldPath.documentID(), in: chunk)
                    .getDocuments()

                for doc in snapshot.documents {
                    let data = doc.data()
                    let key = doc.documentID

                    func readDouble(_ k: String) -> Double {
                        if let v = data[k] as? Double { return v }
                        if let v = data[k] as? Int { return Double(v) }
                        return 0
                    }

                    totals[key] = PastDayTotals(
                        calories: readDouble("calories"),
                        protein: readDouble("protein"),
                        carbohydrates: readDouble("carbohydrates"),
                        fat: readDouble("fat"),
                        waterOz: readDouble("waterOz")
                    )
                }
            } catch {
                print("DEBUG: Failed to load past daily totals chunk: \(error.localizedDescription)")
            }
        }

        await MainActor.run {
            self.pastTotals = totals
        }
    }
}

// MARK: - PastDayTotals

struct PastDayTotals {
    let calories: Double
    let protein: Double
    let carbohydrates: Double
    let fat: Double
    let waterOz: Double
}

extension LoggedFood {
    init(id: UUID, food: Food, timestamp: Date) {
        self.id = id
        self.food = food
        self.timestamp = timestamp
    }
}
