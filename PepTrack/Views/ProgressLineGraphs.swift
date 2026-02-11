//
//  ProgressLineGraphs.swift
//  PepTrack
//
//  Created by Marianne Chuang on 2/10/26.
//

import SwiftUI
import Charts

struct ProgressLineGraphs: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    @State private var selectedTime = "Today"
    
    let timeOptions = ["Today", "Week", "Month"]
    
    var body: some View {
        NavigationStack { // Keep NavigationStack for the title
            ScrollView { // Only one ScrollView
                VStack(spacing: 32) {
                    
                    // MARK: - Time Picker
                    Picker("Time", selection: $selectedTime) {
                        ForEach(timeOptions, id: \.self) { option in
                            Text(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    // MARK: - Nutrient Charts
                    NutrientChartView(
                        nutrientName: "Calories",
                        dataPoints: nutritionData.getDataPoints(for: "calories", period: selectedTime),
                        goal: nutritionData.calorieGoal
                    )
                    
                    NutrientChartView(
                        nutrientName: "Protein",
                        dataPoints: nutritionData.getDataPoints(for: "protein", period: selectedTime),
                        goal: nutritionData.proteinGoal
                    )
                    
                    NutrientChartView(
                        nutrientName: "Carbs",
                        dataPoints: nutritionData.getDataPoints(for: "carbs", period: selectedTime),
                        goal: nutritionData.carbGoal
                    )
                    
                    NutrientChartView(
                        nutrientName: "Fat",
                        dataPoints: nutritionData.getDataPoints(for: "fat", period: selectedTime),
                        goal: nutritionData.fatGoal
                    )
                }
                .padding()
            }
            .navigationTitle("Progress Graphs")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Individual Nutrient Chart
struct NutrientChartView: View {
    let nutrientName: String
    let dataPoints: [DataPoint]
    let goal: Double
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(nutrientName)
                .font(.headline)
            
            Chart {
                // User progress line
                ForEach(dataPoints) { point in
                    LineMark(
                        x: .value("Time", point.timeLabel),
                        y: .value("Amount", point.amount)
                    )
                    .foregroundStyle(.blue)
                    .symbol(Circle())
                }
                
                // Goal line
                RuleMark(y: .value("Goal", goal))
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                    .foregroundStyle(.red)
            }
            .frame(height: 200)
        }
    }
}

// MARK: - DataPoint model
struct DataPoint: Identifiable {
    let id = UUID()
    let timeLabel: String
    let amount: Double
}

extension NutritionData {
    
    func getDataPoints(for nutrient: String, period: String) -> [DataPoint] {
        let calendar = Calendar.current
        let now = Date()
        
        switch period {
        case "Today":
            // Morning, Noon, Evening buckets
            let morning = foodHistory.filter { calendar.component(.hour, from: $0.timestamp) < 12 }
            let noon = foodHistory.filter { calendar.component(.hour, from: $0.timestamp) >= 12 && calendar.component(.hour, from: $0.timestamp) < 17 }
            let evening = foodHistory.filter { calendar.component(.hour, from: $0.timestamp) >= 17 }
            
            return [
                DataPoint(timeLabel: "Morning", amount: sumNutrient(morning, nutrient: nutrient)),
                DataPoint(timeLabel: "Noon", amount: sumNutrient(noon, nutrient: nutrient)),
                DataPoint(timeLabel: "Evening", amount: sumNutrient(evening, nutrient: nutrient))
            ]
            
        case "Week":
            // Sun-Sat
            var points: [DataPoint] = []
            for i in 0..<7 {
                if let day = calendar.date(byAdding: .day, value: -i, to: now) {
                    let dayFoods = foodHistory.filter { calendar.isDate($0.timestamp, inSameDayAs: day) }
                    let weekday = calendar.weekdaySymbols[calendar.component(.weekday, from: day) - 1]
                    points.append(DataPoint(timeLabel: weekday, amount: sumNutrient(dayFoods, nutrient: nutrient)))
                }
            }
            return points.reversed() // so Sun->Sat order
            
        case "Month":
            // Rolling 4 weeks: past 28 days split into 4 weeks
            var points: [DataPoint] = []

            let calendar = Calendar.current
            let now = Date()
            
            for weekIndex in 0..<4 {
                // Week 3 = current week, Week 0 = 4 weeks ago
                let startOffset = -7 * (3 - weekIndex) // weekIndex 0 -> -21 days, weekIndex 3 -> 0 days
                if let weekStart = calendar.date(byAdding: .day, value: startOffset, to: calendar.startOfDay(for: now)),
                   let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) {
                    
                    let weekFoods = foodHistory.filter { $0.timestamp >= weekStart && $0.timestamp <= weekEnd }
                    points.append(DataPoint(timeLabel: "Week \(weekIndex + 1)", amount: sumNutrient(weekFoods, nutrient: nutrient)))
                }
            }

            return points

        default:
            return []
        }
    }
    
    // Helper: sum a nutrient across multiple LoggedFood
    private func sumNutrient(_ loggedFoods: [LoggedFood], nutrient: String) -> Double {
        var total: Double = 0
        
        for logged in loggedFoods {
            guard let nutrients = logged.food.foodNutrients else { continue }
            
            let uniqueNutrients = Dictionary(grouping: nutrients, by: { $0.name ?? "Unknown" })
                .compactMap { $0.value.first }
            
            for n in uniqueNutrients {
                guard let amount = n.amount,
                      let name = n.name?.lowercased() else { continue }
                
                let unit = n.unitName?.uppercased() ?? ""
                
                switch nutrient.lowercased() {
                case "calories" where name.contains("energy") || name.contains("calories"):
                    total += unit.contains("KJ") ? amount / 4.184 : amount
                case "carbs" where name.contains("carbohydrate"):
                    total += unit.contains("MG") ? amount / 1000.0 : amount
                case "fat" where name.contains("fat") || name.contains("total lipid"):
                    total += unit.contains("MG") ? amount / 1000.0 : amount
                case "protein" where name.contains("protein"):
                    total += unit.contains("MG") ? amount / 1000.0 : amount
                default:
                    continue
                }
            }
        }
        
        return total
    }
}
