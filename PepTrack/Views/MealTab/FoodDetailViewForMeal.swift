//
//  FoodDetailViewForMeal.swift
//  PepTrack
//
//  Created by UCSC on 2/11/26.
//

import SwiftUI
import Combine

// Revised FoodDetailView specifically for adding to meals
struct FoodDetailViewForMeal: View {
    let food: Food
    @Binding var selectedFoods: [FoodWithServings]
    @Environment(\.dismiss) var dismiss
    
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
                        .padding(.top, 8)
                    
                    Text("\(servingAmount, specifier: "%.1f") servings")
                        .font(.title2)
                        .bold()
                    
                    Slider(
                        value: $servingAmount,
                        in: 0.5...10,
                        step: 0.5
                    )
                    .padding(.horizontal)
                    
                    // Add to Meal button
                    Button(action: {
                        addToMeal()
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Add to Meal")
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
                        
                        let keyNutrientNames = ["energy", "calories", "protein", "carbohydrate", "total lipid"]
                        let keyNutrients = uniqueNutrients.filter { nutrient in
                            let name = nutrient.name?.lowercased() ?? ""
                            return keyNutrientNames.contains { name.contains($0) }
                        }.sorted { nutrient1, nutrient2 in
                            let name1 = nutrient1.name?.lowercased() ?? ""
                            let name2 = nutrient2.name?.lowercased() ?? ""
                            
                            let order = ["energy", "calories", "protein", "carbohydrate", "total lipid"]
                            let index1 = order.firstIndex { name1.contains($0) } ?? Int.max
                            let index2 = order.firstIndex { name2.contains($0) } ?? Int.max
                            return index1 < index2
                        }
                        
                        let otherNutrients = uniqueNutrients.filter { nutrient in
                            let name = nutrient.name?.lowercased() ?? ""
                            return !keyNutrientNames.contains { name.contains($0) } && nutrient.amount != 0.0
                        }.sorted { ($0.name ?? "") < ($1.name ?? "") }
                        
                        // Display key nutrients first in bold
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
                        
                    } else {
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
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // Add the food to the meal
    private func addToMeal() {
        let foodWithServings = FoodWithServings(food: food, servings: servingAmount)
        selectedFoods.append(foodWithServings)
        dismiss()
    }
}
