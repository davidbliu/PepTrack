//
//  EnterMealDataView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI

struct EnterMealDataView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @Environment(\.dismiss) private var dismiss

    @State private var selectedFoods: [FoodWithServings] = []
    @State private var showingSearch = false
    @State private var showingHistory = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {

                // Reuse existing compact goals display
                NutritionGoalsSummary(nutritionData: nutritionData)
                    .padding(.horizontal)

                Spacer()

                VStack(spacing: 20) {
                    Button {
                        showingSearch = true
                    } label: {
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

                    Button {
                        showingHistory = true
                    } label: {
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

                    Button {
                        // work on later
                    } label: {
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
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding()
            .navigationTitle("Enter meal data")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
            .sheet(isPresented: $showingSearch) {
                SearchView(
                    nutritionData: nutritionData,
                    selectedFoods: $selectedFoods,
                    isForMeal: true
                )
            }
            .sheet(isPresented: $showingHistory) {
                HistoryView(nutritionData: nutritionData)
            }
        }
    }
}
