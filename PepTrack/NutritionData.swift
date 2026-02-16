//
//  NutritionData.swift
//  PepTrack
//
//  Created by UCSC on 1/31/26.
//

import SwiftUI
import Combine
import FirebaseAuth
import FirebaseFirestore

// Structure to store logged food items
struct LoggedFood: Identifiable, Codable {
    let id: UUID
    let food: Food
    let timestamp: Date
    
    init(food: Food) {
        self.id = UUID()
        self.food = food
        self.timestamp = Date()
    }
}

// Structure to store food with serving size
struct FoodWithServings: Identifiable, Codable {
    let id: UUID
    let food: Food
    var servings: Double
    
    init(food: Food, servings: Double = 1.0) {
        self.id = UUID()
        self.food = food
        self.servings = servings
    }
}

// Structure to store a meal (group of foods)
struct Meal: Identifiable, Codable {
    let id: UUID
    var name: String
    var foodsWithServings: [FoodWithServings]
    
    init(name: String, foodsWithServings: [FoodWithServings] = []) {
        self.id = UUID()
        self.name = name
        self.foodsWithServings = foodsWithServings
    }
    
    // Calculate total nutrition for the meal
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
    @Published var proteinGoal: Double = 50
    
    @Published var foodHistory: [LoggedFood] = []
    @Published var meals: [Meal] = []
    @Published var customFoods: [CustomFood] = []
    
    private var cancellables = Set<AnyCancellable>()
    private var authListenerHandle: AuthStateDidChangeListenerHandle?

    init() {
        Publishers.CombineLatest4($calories, $carbohydrates, $fat, $protein)
            .dropFirst()
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak self] _, _, _, _ in
                guard let self else { return }
                Task {
                    await self.saveDailyTotalsForToday()
                }
            }
            .store(in: &cancellables)
        
        // Keep NutritionData in sync with the currently signed-in Firebase user
        authListenerHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            
            Task {
                if user == nil {
                    await MainActor.run {
                        self.calories = 0.0
                        self.carbohydrates = 0.0
                        self.fat = 0.0
                        self.protein = 0.0
                        self.foodHistory = []
                    }
                } else {
                    await self.loadDailyTotalsForCurrentUser()
                    await self.loadHistoryForCurrentUser()
                }
            }
        }
    }
    
    func reset(saveToFirestore: Bool = true) {
        calories = 0.0
        carbohydrates = 0.0
        fat = 0.0
        protein = 0.0
        
        if saveToFirestore {
            Task {
                await saveDailyTotalsForToday()
            }
        }
    }
    
    func addToHistory(food: Food) {
        let loggedFood = LoggedFood(food: food)
        foodHistory.insert(loggedFood, at: 0) // Add to beginning
        
        // Keep only last 20 items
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
            await MainActor.run {
                self.foodHistory = []
            }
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
            
            await MainActor.run {
                self.foodHistory = items
            }
        } catch {
            print("DEBUG: Failed to load food history with error \(error.localizedDescription)")
        }
    }
    
    func loadDailyTotalsForCurrentUser() async {
        guard let uid = Auth.auth().currentUser?.uid else {
            await MainActor.run {
                self.calories = 0.0
                self.carbohydrates = 0.0
                self.fat = 0.0
                self.protein = 0.0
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
            
            // IMPORTANT: if there's no doc (brand new user), force totals to 0
            guard let data = doc.data() else {
                await MainActor.run {
                    self.calories = 0.0
                    self.carbohydrates = 0.0
                    self.fat = 0.0
                    self.protein = 0.0
                }
                return
            }
            
            let cals = data["calories"] as? Double ?? 0.0
            let carbs = data["carbohydrates"] as? Double ?? 0.0
            let fat = data["fat"] as? Double ?? 0.0
            let protein = data["protein"] as? Double ?? 0.0
            
            await MainActor.run {
                self.calories = cals
                self.carbohydrates = carbs
                self.fat = fat
                self.protein = protein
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
                "foodData": foodData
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
            "updatedAt": Timestamp(date: Date())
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

    func addMeal(_ meal: Meal) {
        meals.append(meal)
    }

    func deleteMeal(_ meal: Meal) {
        meals.removeAll { $0.id == meal.id }
    }

    func updateMeal(_ meal: Meal, newName: String, newFoods: [FoodWithServings]) {
        if let index = meals.firstIndex(where: { $0.id == meal.id }) {
            meals[index] = Meal(
                name: newName,
                foodsWithServings: newFoods
            )
        }
    }

    func addCustomFood(_ customFood: CustomFood) {
        customFoods.append(customFood)
    }

    func updateCustomFood(_ customFood: CustomFood) {
        if let index = customFoods.firstIndex(where: { $0.id == customFood.id }) {
            customFoods[index] = customFood
        }
    }

    func deleteCustomFood(_ customFood: CustomFood) {
        customFoods.removeAll { $0.id == customFood.id }
    }
}

private extension LoggedFood {
    init(id: UUID, food: Food, timestamp: Date) {
        self.id = id
        self.food = food
        self.timestamp = timestamp
    }
}
