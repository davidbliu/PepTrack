//
//  ContentView.swift
//  PepTrack
//
//  Created by UCSC on 1/27/26.
//

import SwiftUI
import Combine

struct ContentView: View {
    @State private var fdcItem: String = ""
    @State private var foodsList: [Food] = []
    @State private var errorMessage: String?
    @State private var isLoading = false
    @State private var selectedFood: Food? // <-- selected item
    
    @State private var debounceTimer: AnyCancellable? // for debouncing
    
    let apiKey = "tdfxlUFDJIHrDDIe4ay0jCL6jurwB5bFoo4yLGiT" // Should probably store this in our database
    
    // Body of the page
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                
                // Search bar -- Definetly should change this is be a pop-up window later
                TextField("Enter Food Item", text: $fdcItem)
                    .textFieldStyle(.roundedBorder)
                    .padding()
#if os(iOS)
                    .keyboardType(.default)
#endif
                    .onChange(of: fdcItem) { oldValue, newValue in
                        debounceTimer?.cancel()
                        debounceTimer = Just(newValue)
                            .delay(for: .milliseconds(300), scheduler: RunLoop.main)
                            .sink { _ in
                                Task {
                                    await fetchNutrition()
                                }
                            }
                        }
                
                // Loading circle
                if isLoading {
                    ProgressView()
                }
                
                // Error message if bad call
                if let errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
                
                // The list of the 5(Cna revist if we want more or less) closest mathces
                List(foodsList, id: \.fdcId) { food in
                    Button {
                        selectedFood = food // The tapped food
                    } label: {
                        Text(food.description ?? "")
                            .foregroundColor(.blue)
                    }
                }
            }
            .padding()
            .navigationTitle("FDC Nutrition Lookup")
            .sheet(item: $selectedFood) { food in
                FoodDetailView(food: food)
            }
        }
    }
    
    // Every time a text is entered, search FDC
    @MainActor
    private func fetchNutrition() async {
        isLoading = true
        errorMessage = nil
        foodsList = []
        
        do {
            // Search for foods
            let foods = try await searchFoods(query: fdcItem, apiKey: apiKey)
            
            let firstFiveFoods = Array(foods.prefix(5))
            
            // Found foods
            if !firstFiveFoods.isEmpty {
                foodsList = firstFiveFoods
            } else { // Did not find foods
                errorMessage = "No food found for FDC ID \(fdcItem)"
            }
        } catch { // Error
            errorMessage = error.localizedDescription
        }
        
        // Once found, stop loading
        isLoading = false
    }
}

// The details of a food item
struct FoodDetailView: View {
    let food: Food
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    // Description/name of food
                    Text(food.description ?? "Unknown Food")
                        .font(.title)
                        .bold()
                    
                    // Type of food
                    Text("Data Type: \(food.dataType ?? "N/A")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    // When it was added to the API
                    Text("Published: \(food.publishedDate ?? "N/A")")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    // Display all nutrients
                    if let nutrients = food.foodNutrients, !nutrients.isEmpty {
                        Divider()
                            .padding(.vertical, 8)
                        
                        Text("Nutrients:")
                            .font(.headline)
                            .padding(.bottom, 4)
                        
                        ForEach(nutrients) { nutrient in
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
                    } else { // Not nutrient info available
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
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }
}

