//
//  ProgressPage.swift
//  PepTrack
//
//  Created by Marianne Chuang on 2/10/26.
//


import SwiftUI

struct ProgressPage: View {
    
    // MARK: - Time Selection
    @State private var selectedTime = "Today"
    let timeOptions = ["Today", "Week", "Month"]
    
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
//    @EnvironmentObject var nutritionData: NutritionData
    
//    var caloriesCurrent: Double {
//        switch selectedTime {
//        case "Today":
//            return 2100
//        case "Week":
//            return 14500
//        case "Month":
//            return 60000
//        default:
//            return 0
//        }
//    }
//
//    var caloriesGoal: Double {
//        switch selectedTime {
//        case "Today":
//            return 2500
//        case "Week":
//            return 17500
//        case "Month":
//            return 75000
//        default:
//            return 0
//        }
//    }
//    
//    var waterCurrent: Double {
//        switch selectedTime {
//        case "Today":
//            return 75
//        case "Week":
//            return 500
//        case "Month":
//            return 600
//        default:
//            return 0
//        }
//    }
//
//    var waterGoal: Double {
//        switch selectedTime {
//        case "Today":
//            return 80
//        case "Week":
//            return 560
//        case "Month":
//            return 2000
//        default:
//            return 0
//        }
//    }
//    
//    var proteinCurrent: Double {
//        switch selectedTime {
//        case "Today":
//            return 13
//        case "Week":
//            return 50
//        case "Month":
//            return 130
//        default:
//            return 0
//        }
//    }
//
//    var proteinGoal: Double {
//        switch selectedTime {
//        case "Today":
//            return 15
//        case "Week":
//            return 80
//        case "Month":
//            return 250
//        default:
//            return 0
//        }
//    }

//    // MARK: - Fake Data (for now)
//    let caloriesCurrent = 2100.0
//    let caloriesGoal = 2500.0
//    
//    let waterCurrent = 80.0
//    let waterGoal = 100.0
    
//    let proteinCurrent = 120.0
//    let proteinGoal = 150.0
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                
                // Segmented Control
                Picker("Time", selection: $selectedTime) {
                    ForEach(timeOptions, id: \.self) { option in
                        Text(option)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                
                // Progress Cards
                ProgressCard(
                    title: "Calories",
                    current: nutritionData.calories,
                    goal: nutritionData.calorieGoal,
                    color: .orange
                )
                
                ProgressCard(
                    title: "Carbohydrates",
                    current: nutritionData.carbohydrates,
                    goal: nutritionData.carbGoal,
                    color: .orange
                )

                
                ProgressCard(
                    title: "Fat",
                    current: nutritionData.fat,
                    goal: nutritionData.fatGoal,
                    color: .blue
                )
                
                ProgressCard(
                    title: "Protein",
                    current: nutritionData.protein,
                    goal: nutritionData.proteinGoal,
                    color: .green
                )
                
                Spacer()
            }
            .padding()
            .navigationTitle("Progress")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()  // closes the sheet
                    }
                }
            }
        }
    }
}

struct ProgressCard: View {
    
    let title: String
    let current: Double
    let goal: Double
    let color: Color
    
    var progress: Double {
        guard goal > 0 else { return 0 }
        return min(current / goal, 1.0)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            
            Text(title)
                .font(.headline)
            
            Text("\(Int(current)) / \(Int(goal))")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            // Progress Bar
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 12)
                    
                    RoundedRectangle(cornerRadius: 6)
                        .fill(color)
                        .frame(width: geometry.size.width * progress, height: 12)
                }
            }
            .frame(height: 12)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemGray6))
        )
    }
}
