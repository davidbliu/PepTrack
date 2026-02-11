//
//  ContentView.swift
//  PepTrack
//
//  Created by UCSC on 1/27/26.
//

import SwiftUI
import Combine

// The main content for the app
struct ContentView: View {
    @StateObject private var nutritionData = NutritionData()
//    @EnvironmentObject var nutritionData: NutritionData
    @State private var selectedFood: Food? // Selected item
    @State private var showingSearch = false // Show search view
    @State private var showingHistory = false // Show history view
    @State private var showingProgress = false // Show progress page

    
    let apiKey = "tdfxlUFDJIHrDDIe4ay0jCL6jurwB5bFoo4yLGiT"
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                
                // Compact Goals Display
                NutritionGoalsSummary(nutritionData: nutritionData)
                    .padding(.horizontal)
                
                // Main Menu Buttons Search, History, and Add (which will have sub menus for 'Groups' and 'Item')
                VStack(spacing: 20) {
                    Spacer()
                    
                    Button(action: {
                        showingSearch = true
                    }) {
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .font(.title2)
                            Text("Search")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    
                    Button(action: {
                        showingHistory = true
                    }) {
                        HStack {
                            Image(systemName: "clock")
                                .font(.title2)
                            Text("History")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    
                    Button(action: {
                        // Add action. I will implement this later
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                            Text("Add")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.purple)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    
                    Button(action: {
                        showingProgress = true
                    }) {
                        HStack {
                            Image(systemName: "chart.bar.fill")
                                .font(.title2)
                            Text("Progress")
                                .font(.title3)
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                    }
                    
                    Spacer()
                }
                .padding(.horizontal)
            }
            .padding()
            .navigationTitle("PepTrack")
            .sheet(isPresented: $showingSearch) {
                SearchView(nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView(nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingProgress) {
//                ProgressPage(nutritionData: nutritionData)
                ProgressLineGraphs(nutritionData: nutritionData)
            }
            .sheet(item: $selectedFood) { food in
                FoodDetailView(food: food, nutritionData: nutritionData)
            }
        }
    }
}
