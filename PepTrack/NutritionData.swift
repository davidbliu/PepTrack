//
//  NutritionData.swift
//  PepTrack
//
//  Created by UCSC on 1/31/26.
//

import SwiftUI
import Combine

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
    
    func reset() {
        calories = 0.0
        carbohydrates = 0.0
        fat = 0.0
        protein = 0.0
    }
    
    func addToHistory(food: Food) {
        let loggedFood = LoggedFood(food: food)
        foodHistory.insert(loggedFood, at: 0) // Add to beginning
        
        // Keep only last 20 items
        if foodHistory.count > 20 {
            foodHistory = Array(foodHistory.prefix(20))
        }
    }
}
