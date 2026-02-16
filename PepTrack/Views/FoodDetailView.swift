//
//  FoodDetailView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// The details of the food view
struct FoodDetailView: View {
    let food: Food
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    @State private var showingAddedAlert = false
    @State private var servingAmount: Double = 1.0
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(food.description ?? "Unknown Food")
                        .font(.title)
                        .bold()
                    
                    Text("Data Type: \(food.dataType ?? "N/A")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("Published: \(food.publishedDate ?? "N/A")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("How many servings?")
                        .font(.headline)
                    
                    Text("\(servingAmount, specifier: "%.1f") servings")
                        .font(.title2)
                        .bold()
                    
                    Slider(
                        value: $servingAmount,
                        in: 0.5...10,
                        step: 0.5
                    )
                    .padding(.horizontal)
                    
                    // Add to Log button
                    Button(action: {
                        addToTracker()
                        showingAddedAlert = true
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add to Tracker")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                    }
                    .padding(.top, 16)
                    
                    if let nutrients = food.foodNutrients, !nutrients.isEmpty {
                        Divider()
                            .padding(.vertical, 8)
                        
                        Text("Nutrients:")
                            .font(.headline)
                            .padding(.bottom, 4)
                        
                        // Filter for unique nutrients based on name
                        let uniqueNutrients = Dictionary(grouping: nutrients, by: { $0.name ?? "Unknown" })
                            .compactMap { $0.value.first }
                        
                        // These are the import nutrients. Later in development we can add these to the base view and the other nutrients to an 'advanced' view. For now this works
                        let keyNutrientNames = ["energy", "calories", "protein", "carbohydrate", "total lipid"]
                        let keyNutrients = uniqueNutrients.filter { nutrient in
                            let name = nutrient.name?.lowercased() ?? ""
                            return keyNutrientNames.contains { name.contains($0) }
                        }.sorted { nutrient1, nutrient2 in
                            // Specific order for these
                            let name1 = nutrient1.name?.lowercased() ?? ""
                            let name2 = nutrient2.name?.lowercased() ?? ""
                            
                            let order = ["energy", "calories", "protein", "carbohydrate", "total lipid"]
                            let index1 = order.firstIndex { name1.contains($0) } ?? Int.max
                            let index2 = order.firstIndex { name2.contains($0) } ?? Int.max
                            return index1 < index2
                        }
                        
                        // 'Advanced' nutrients are sorted alphabetically. Only are displaying values > 0 as to not add too much clutter
                        let otherNutrients = uniqueNutrients.filter { nutrient in
                            let name = nutrient.name?.lowercased() ?? ""
                            return !keyNutrientNames.contains { name.contains($0) } && nutrient.amount != 0.0
                            }.sorted { ($0.name ?? "") < ($1.name ?? "") }
                        
                        // Display key nutrients first in bold (this is the solution for now until we do 'advanced' setting)
                        ForEach(keyNutrients) { nutrient in
                            HStack {
                                Text(nutrient.name ?? "Unknown")
                                    .font(.body)
                                    .fontWeight(.bold)
                                Spacer()
                                if let amount = nutrient.amount {
                                    Text(String(format: "%.2f %@", amount, nutrient.unitName ?? ""))
                                        .font(.body)
                                        .fontWeight(.bold)
                                        .foregroundColor(.primary)
                                } else {
                                    Text("N/A")
                                        .font(.body)
                                        .fontWeight(.bold)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                            Divider()
                        }
                        
                        // Display other nutrients
                        ForEach(otherNutrients) { nutrient in
                            HStack {
                                Text(nutrient.name ?? "Unknown")
                                    .font(.body)
                                Spacer()
                                if let amount = nutrient.amount {
                                    Text(String(format: "%.2f %@", amount, nutrient.unitName ?? ""))
                                        .font(.body)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("N/A")
                                        .font(.body)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                            Divider()
                        }
                        
                    } else { // In the event there is no nutrient information avalilbe. This does happen for some items
                        Divider()
                            .padding(.vertical, 8)
                        Text("No nutrient information available")
                            .italic()
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                }
                .padding()
            }
            .navigationTitle("Nutrition Info")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Added to Tracker", isPresented: $showingAddedAlert) { // Alert for when a user logs an item
                Button("OK", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("Nutrition values have been added to your daily tracker.")
            }
        }
    }
    
    // Add a food item to the log
    private func addToTracker() {
        guard let nutrients = food.foodNutrients else { return }
        
        // Get unique nutrients (same logic as display)
        let uniqueNutrients = Dictionary(grouping: nutrients, by: { $0.name ?? "Unknown" })
            .compactMap { $0.value.first }
        
        // Track which categories we've already added to avoid duplicates. This was an issue in devlopment. For whatever reason, the same nutrients would show up multiple times
        var caloriesAdded = false
        var carbsAdded = false
        var fatAdded = false
        var proteinAdded = false
        
        for nutrient in uniqueNutrients {
            guard let amount = nutrient.amount,
                  let name = nutrient.name?.lowercased() else { continue }
            
            let unit = nutrient.unitName?.uppercased() ?? ""
            
            let servingAmount = amount * servingAmount
            
            // Match nutrient names to tracker categories and convert units if needed
            if !caloriesAdded && (name.contains("energy") || name.contains("calories")) {
                // Convert kilojoules to kilocalories if needed (1 kcal = 4.184 kJ)
                if unit.contains("KJ") {
                    nutritionData.calories += servingAmount / 4.184
                } else {
                    nutritionData.calories += servingAmount
                }
                caloriesAdded = true
            } else if !carbsAdded && name.contains("carbohydrate") {
                // Convert to grams if needed
                if unit.contains("MG") {
                    nutritionData.carbohydrates += servingAmount / 1000.0
                } else {
                    nutritionData.carbohydrates += servingAmount
                }
                carbsAdded = true
            } else if !fatAdded && (name.contains("total lipid") || name.contains("fat")) {
                // Convert to grams if needed
                if unit.contains("MG") {
                    nutritionData.fat += servingAmount / 1000.0
                } else {
                    nutritionData.fat += servingAmount
                }
                fatAdded = true
            } else if !proteinAdded && name.contains("protein") {
                // Convert to grams if needed
                if unit.contains("MG") {
                    nutritionData.protein += servingAmount / 1000.0
                } else {
                    nutritionData.protein += servingAmount
                }
                proteinAdded = true
            }
        }
        
        // Add to history only if food does not already appear in it
        if !nutritionData.foodHistory.contains(where: { $0.food.fdcId == food.fdcId }) {
            nutritionData.addToHistory(food: food)
        }
    }
}
