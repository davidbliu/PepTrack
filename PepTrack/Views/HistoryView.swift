//
//  HistoryView.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// History View popup window showing last 20 logged items
struct HistoryView: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                if nutritionData.foodHistory.isEmpty {
                    // No log history
                    VStack(spacing: 16) {
                        Image(systemName: "clock")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No History Yet")
                            .font(.title2)
                            .fontWeight(.semibold)
                        Text("Foods you log will appear here")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else { // Log history is not empty
                    List(nutritionData.foodHistory) { loggedFood in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(loggedFood.food.description ?? "Unknown Food")
                                    .font(.body)
                                    .fontWeight(.medium)
                                
                                Text(formatDate(loggedFood.timestamp))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            // Button to easily relog an item
                            Button(action: {
                                relogFood(loggedFood.food)
                            }) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.blue)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // Want date to be formatted a specific way (relative to the moment)
    private func formatDate(_ date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
    
    // Easily relog a food item (basically the same code as the version in FoodDetailView)
    private func relogFood(_ food: Food) {
        guard let nutrients = food.foodNutrients else { return }
        
        // Get unique nutrients
        let uniqueNutrients = Dictionary(grouping: nutrients, by: { $0.name ?? "Unknown" })
            .compactMap { $0.value.first }
        
        var caloriesAdded = false
        var carbsAdded = false
        var fatAdded = false
        var proteinAdded = false
        
        for nutrient in uniqueNutrients {
            guard let amount = nutrient.amount,
                  let name = nutrient.name?.lowercased() else { continue }
            
            let unit = nutrient.unitName?.uppercased() ?? ""
            
            // Unit conversion if needed
            if !caloriesAdded && (name.contains("energy") || name.contains("calories")) {
                if unit.contains("KJ") {
                    nutritionData.calories += amount / 4.184
                } else {
                    nutritionData.calories += amount
                }
                caloriesAdded = true
            } else if !carbsAdded && name.contains("carbohydrate") {
                if unit.contains("MG") {
                    nutritionData.carbohydrates += amount / 1000.0
                } else {
                    nutritionData.carbohydrates += amount
                }
                carbsAdded = true
            } else if !fatAdded && (name.contains("total lipid") || name.contains("fat")) {
                if unit.contains("MG") {
                    nutritionData.fat += amount / 1000.0
                } else {
                    nutritionData.fat += amount
                }
                fatAdded = true
            } else if !proteinAdded && name.contains("protein") {
                if unit.contains("MG") {
                    nutritionData.protein += amount / 1000.0
                } else {
                    nutritionData.protein += amount
                }
                proteinAdded = true
            }
        }
    }
}
