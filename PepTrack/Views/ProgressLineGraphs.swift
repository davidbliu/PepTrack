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
                    // MARK: - Progress Summary Header
                    ProgressSummaryHeader(nutritionData: nutritionData)
                    
                    // MARK: - Time Picker
                    Picker("Time", selection: $selectedTime) {
                        ForEach(timeOptions, id: \.self) { option in
                            Text(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    let showGoal = selectedTime != "Today"

                    NutrientChartView(
                        nutrientName: "Calories",
                        dataPoints: nutritionData.getDataPoints(for: "calories", period: selectedTime),
                        goal: showGoal ? nutritionData.calorieGoal : nil,
                        streak: nutritionData.calorieStreak
                    )

                    NutrientChartView(
                        nutrientName: "Protein",
                        dataPoints: nutritionData.getDataPoints(for: "protein", period: selectedTime),
                        goal: showGoal ? nutritionData.proteinGoal : nil,
                        streak: nutritionData.proteinStreak
                    )

                    NutrientChartView(
                        nutrientName: "Carbs",
                        dataPoints: nutritionData.getDataPoints(for: "carbs", period: selectedTime),
                        goal: showGoal ? nutritionData.carbGoal : nil,
                        streak: nutritionData.carbStreak
                    )

                    NutrientChartView(
                        nutrientName: "Fat",
                        dataPoints: nutritionData.getDataPoints(for: "fat", period: selectedTime),
                        goal: showGoal ? nutritionData.fatGoal : nil,
                        streak: nutritionData.fatStreak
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
    let goal: Double?
    let streak: Int? // optional

    var body: some View {
        VStack(alignment: .leading) {
            
            // Metric title + streak
            HStack {
                Text(nutrientName)
                    .font(.headline)
                Spacer()
                if let streak = streak {
                    Text("🔥 \(streak)-day streak")
                        .font(.subheadline)
                        .foregroundColor(streakColor(for: streak))
                }
            }
            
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
                if let goal = goal {
                    RuleMark(y: .value("Goal", goal))
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5]))
                        .foregroundStyle(.red)
                }
            }
            .frame(height: 200)
        }
    }
    
    // MARK: - Helper: streak color
    private func streakColor(for streak: Int) -> Color {
        switch streak {
        case 0: return .gray
        case 1...2: return .orange
        default: return .green
        }
    }
}

// MARK: - DataPoint model
struct DataPoint: Identifiable {
    let id = UUID()
    let timeLabel: String
    var amount: Double
}

// MARK: - Progress Summary Header
struct ProgressSummaryHeader: View {
    @ObservedObject var nutritionData: NutritionData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            
            // 📝 Logging Streak
            HStack {
                Text("📝 \(nutritionData.currentLoggingStreak) Day Logging Streak")
                    .font(.headline)
                Spacer()
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .shadow(radius: 4)
    }
}

extension NutritionData {
    var calorieStreak: Int { nutrientStreak(for: "calories") }
        var proteinStreak: Int { nutrientStreak(for: "protein") }
        var carbStreak: Int { nutrientStreak(for: "carbs") }
        var fatStreak: Int { nutrientStreak(for: "fat") }

        private func nutrientStreak(for nutrient: String) -> Int {
            var streak = 0
            let calendar = Calendar.current
            var currentDate = Date()

            while true {
                // foods for this nutrient on currentDate
                let foodsForDay = foodHistory.filter {
                    calendar.isDate($0.timestamp, inSameDayAs: currentDate)
                }

                let total = sumNutrient(foodsForDay, nutrient: nutrient)
                let goalValue: Double
                switch nutrient.lowercased() {
                case "calories": goalValue = calorieGoal
                case "protein": goalValue = proteinGoal
                case "carbs": goalValue = carbGoal
                case "fat": goalValue = fatGoal
                default: goalValue = 0
                }

                // consider goal met if within ±10%
                let lower = goalValue * 0.9
                let upper = goalValue * 1.1

                if total >= lower && total <= upper {
                    streak += 1
                } else {
                    break
                }

                guard let previous = calendar.date(byAdding: .day, value: -1, to: currentDate) else { break }
                currentDate = previous
            }

            return streak
        }
    
    func getDataPoints(for nutrient: String, period: String) -> [DataPoint] {
        let calendar = Calendar.current
        let now = Date()
        
        switch period {
        case "Today":
            let calendar = Calendar.current
            let now = Date()
            guard let startDate = calendar.date(byAdding: .hour, value: -23, to: now) else { return [] }

            // Define meal buckets
            let buckets: [(label: String, range: ClosedRange<Int>)] = [
                ("Breakfast", 5...11),
                ("Lunch", 12...16),
                ("Dinner", 17...21),
                ("Late Night", 22...23)  // Will handle 0-4 separately
            ]

            var points: [DataPoint] = []

            // Loop through buckets
            for bucket in buckets {
                let foodsInBucket = foodHistory.filter {
                    let hour = calendar.component(.hour, from: $0.timestamp)
                    let inLast24h = $0.timestamp >= startDate && $0.timestamp <= now
                    return inLast24h && bucket.range.contains(hour)
                }
                points.append(
                    DataPoint(timeLabel: bucket.label, amount: sumNutrient(foodsInBucket, nutrient: nutrient))
                )
            }

            // Handle Late Night early hours (0am–4am)
            let lateNightFoods = foodHistory.filter {
                let hour = calendar.component(.hour, from: $0.timestamp)
                let inLast24h = $0.timestamp >= startDate && $0.timestamp <= now
                return inLast24h && (0...4).contains(hour)
            }

            if let lateNightIndex = points.firstIndex(where: { $0.timeLabel == "Late Night" }) {
                points[lateNightIndex].amount += sumNutrient(lateNightFoods, nutrient: nutrient)
            }

            // Rotate array so current bucket is rightmost
            let currentHour = calendar.component(.hour, from: now)
            var rotationIndex = 0
            if (5...11).contains(currentHour) { rotationIndex = 0 }
            else if (12...16).contains(currentHour) { rotationIndex = 1 }
            else if (17...21).contains(currentHour) { rotationIndex = 2 }
            else { rotationIndex = 3 } // Late Night

//            points = Array(points[rotationIndex+1...] + points[0...rotationIndex])
            points = Array(points[(rotationIndex+1)...]) + Array(points[0...rotationIndex])

            return points
            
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
    
    // MARK: - Today Totals

    var todayFoods: [LoggedFood] {
        let calendar = Calendar.current
        return foodHistory.filter {
            calendar.isDateInToday($0.timestamp)
        }
    }

    var todayCalories: Double {
        sumNutrient(todayFoods, nutrient: "calories")
    }

    var caloriePercentToday: Double {
        guard calorieGoal > 0 else { return 0 }
        return todayCalories / calorieGoal
    }
    
    // MARK: - Logging Streak

    var currentLoggingStreak: Int {
        var streak = 0
        let calendar = Calendar.current
        var currentDate = Date()
        
        while true {
            let foodsForDay = foodHistory.filter {
                calendar.isDate($0.timestamp, inSameDayAs: currentDate)
            }
            
            if foodsForDay.isEmpty {
                break
            }
            
            streak += 1
            
            guard let previous = calendar.date(byAdding: .day, value: -1, to: currentDate) else { break }
            currentDate = previous
        }
        
        return streak
    }
    // MARK: - Nutrition Streak

    private func didMeetCalorieGoal(on date: Date) -> Bool {
        let calendar = Calendar.current
        
        let foodsForDay = foodHistory.filter {
            calendar.isDate($0.timestamp, inSameDayAs: date)
        }
        
        let total = sumNutrient(foodsForDay, nutrient: "calories")
        
        let lowerBound = calorieGoal * 0.9
        let upperBound = calorieGoal * 1.1
        
        return total >= lowerBound && total <= upperBound
    }

    var currentNutritionStreak: Int {
        var streak = 0
        let calendar = Calendar.current
        var currentDate = Date()
        
        while didMeetCalorieGoal(on: currentDate) {
            streak += 1
            
            guard let previous = calendar.date(byAdding: .day, value: -1, to: currentDate) else { break }
            currentDate = previous
        }
        
        return streak
    }
    
        // increments nutrition streak if user hits all their targets for the day
        var allMacrosStreak: Int {
            var streak = 0
            let calendar = Calendar.current
            var currentDate = Date()
            
            while true {
                let foodsForDay = foodHistory.filter {
                    calendar.isDate($0.timestamp, inSameDayAs: currentDate)
                }
                
                let calories = sumNutrient(foodsForDay, nutrient: "calories")
                let protein  = sumNutrient(foodsForDay, nutrient: "protein")
                let carbs    = sumNutrient(foodsForDay, nutrient: "carbs")
                let fat      = sumNutrient(foodsForDay, nutrient: "fat")
                
                func withinRange(_ value: Double, goal: Double) -> Bool {
                    guard goal > 0 else { return false }
                    return value >= goal * 0.9 && value <= goal * 1.1
                }
                
                let allMet = withinRange(calories, goal: calorieGoal)
                          && withinRange(protein,  goal: proteinGoal)
                          && withinRange(carbs,    goal: carbGoal)
                          && withinRange(fat,      goal: fatGoal)
                
                if allMet {
                    streak += 1
                } else {
                    break
                }
                
                guard let previous = calendar.date(byAdding: .day, value: -1, to: currentDate) else { break }
                currentDate = previous
            }
            
            return streak
        }
    }
