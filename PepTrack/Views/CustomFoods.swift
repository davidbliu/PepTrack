//
//  CustomFood.swift
//  PepTrack
//
//  Created by UCSC on 2/8/26.
//

import Foundation

struct CustomFood: Identifiable, Codable {
    let id: UUID
    var name: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var createdDate: Date
    
    init(id: UUID = UUID(), name: String, calories: Double, protein: Double, carbs: Double, fat: Double, createdDate: Date = Date()) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.createdDate = createdDate
    }
    
    // Convert CustomFood to Food for compatibility with existing code
    func toFood() -> Food {
        let caloriesNutrient = Nutrient(
            nutrientId: 1008,
            nutrientName: "Energy",
            nutrientNumber: "208",
            unitName: "kcal",
            value: calories
        )
        
        let proteinNutrient = Nutrient(
            nutrientId: 1003,
            nutrientName: "Protein",
            nutrientNumber: "203",
            unitName: "g",
            value: protein
        )
        
        let carbsNutrient = Nutrient(
            nutrientId: 1005,
            nutrientName: "Carbohydrate, by difference",
            nutrientNumber: "205",
            unitName: "g",
            value: carbs
        )
        
        let fatNutrient = Nutrient(
            nutrientId: 1004,
            nutrientName: "Total lipid (fat)",
            nutrientNumber: "204",
            unitName: "g",
            value: fat
        )
        
        return Food(
            fdcId: Int(id.hashValue),
            description: name,
            dataType: "Custom",
            publishedDate: nil,
            foodNutrients: [caloriesNutrient, proteinNutrient, carbsNutrient, fatNutrient]
        )
    }
}
