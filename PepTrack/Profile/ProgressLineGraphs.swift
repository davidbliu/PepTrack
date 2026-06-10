//
//  ProgressLineGraphs.swift
//  PepTrack
//
//  Created by Marianne Chuang on 2/10/26.
//

import Charts
import FirebaseAuth
import SwiftUI

struct ProgressLineGraphs: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss
    @State private var selectedTime = "Today"

    let timeOptions = ["Today", "Week", "Month"]

    var body: some View {
        NavigationStack { // Keep NavigationStack for the title
            ScrollView { // Only one ScrollView
                VStack(spacing: 32) {
                    // MARK: - Weekly Summary

                    WeeklySummaryCard(nutritionData: nutritionData)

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
                        dataPoints: nutritionData.getDataPoints(for: "calories", period: selectedTime, todayTotal: nutritionData.calories),
                        goal: showGoal ? nutritionData.calorieGoal : nil,
                        streak: nutritionData.calorieStreak
                    )

                    NutrientChartView(
                        nutrientName: "Protein",
                        dataPoints: nutritionData.getDataPoints(for: "protein", period: selectedTime, todayTotal: nutritionData.protein),
                        goal: showGoal ? nutritionData.proteinGoal : nil,
                        streak: nutritionData.proteinStreak
                    )

                    NutrientChartView(
                        nutrientName: "Carbs",
                        dataPoints: nutritionData.getDataPoints(for: "carbs", period: selectedTime, todayTotal: nutritionData.carbohydrates),
                        goal: showGoal ? nutritionData.carbGoal : nil,
                        streak: nutritionData.carbStreak
                    )

                    NutrientChartView(
                        nutrientName: "Fat",
                        dataPoints: nutritionData.getDataPoints(for: "fat", period: selectedTime, todayTotal: nutritionData.fat),
                        goal: showGoal ? nutritionData.fatGoal : nil,
                        streak: nutritionData.fatStreak
                    )

                    NutrientChartView(
                        nutrientName: "Water",
                        dataPoints: nutritionData.getWaterDataPoints(period: selectedTime),
                        goal: showGoal ? nutritionData.waterGoal : nil,
                        streak: nutritionData.waterStreak,
                        isWater: true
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
    var isWater: Bool = false

    var body: some View {
        VStack(alignment: .leading) {
            // Metric title + streak
            HStack {
                Text(nutrientName)
                    .font(.headline)
                Spacer()
                if let streak {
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
                    .foregroundStyle(isWater ? Color(red: 0.66, green: 0.86, blue: 1.0) : Color.blue)
                    .symbol(Circle())
                }

                // Goal line
                if let goal {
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
        case 0: .gray
        case 1 ... 2: .orange
        default: .green
        }
    }
}

// MARK: - DataPoint model

struct DataPoint: Identifiable {
    let id = UUID()
    let timeLabel: String
    var amount: Double
}

// MARK: - Weekly Summary Card

struct WeeklySummaryCard: View {
    @ObservedObject var nutritionData: NutritionData

    private let iceBlue = Color(red: 0.35, green: 0.72, blue: 1.0)

    private var onboardingDataKey: String {
        let uid = Auth.auth().currentUser?.uid ?? "unknown"
        return "onboardingData.\(uid)"
    }

    private var onboardingData: OnboardingData? {
        guard let json = UserDefaults.standard.string(forKey: "onboardingData.\(Auth.auth().currentUser?.uid ?? "unknown")"),
              let data = json.data(using: .utf8)
        else { return nil }
        return try? JSONDecoder().decode(OnboardingData.self, from: data)
    }

    private func shows(_ metric: MetricPreference) -> Bool {
        let metrics = onboardingData?.metrics ?? []
        if metrics.isEmpty { return metric != .hydration }
        return metrics.contains(metric)
    }

    // Last 7 days of snapshots (not including today)
    private var weekSnapshots: [PastDayTotals] {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let calendar = Calendar.current
        let today = Date()
        var result: [PastDayTotals] = []
        for i in 1...7 {
            if let date = calendar.date(byAdding: .day, value: -i, to: today) {
                let key = formatter.string(from: date)
                if let snapshot = nutritionData.pastTotals[key] {
                    result.append(snapshot)
                }
            }
        }
        return result
    }

    // Include today in the 7-day window for averages
    private var allSevenDays: [(cal: Double, protein: Double, carbs: Double, fat: Double, water: Double)] {
        var result = weekSnapshots.map {
            (cal: $0.calories, protein: $0.protein, carbs: $0.carbohydrates, fat: $0.fat, water: $0.waterOz)
        }
        // Prepend today's live values
        result.insert((
            cal: nutritionData.calories,
            protein: nutritionData.protein,
            carbs: nutritionData.carbohydrates,
            fat: nutritionData.fat,
            water: nutritionData.waterOz
        ), at: 0)
        return Array(result.prefix(7))
    }

    private var daysWithData: Int { allSevenDays.count }

    private func avgCalories() -> Double {
        guard daysWithData > 0 else { return 0 }
        return allSevenDays.map(\.cal).reduce(0, +) / Double(daysWithData)
    }

    private func daysHitGoal(keyPath: KeyPath<(cal: Double, protein: Double, carbs: Double, fat: Double, water: Double), Double>, goal: Double) -> Int {
        allSevenDays.filter { $0[keyPath: keyPath] >= goal }.count
    }

    private let totalDaysInWeek = 7

    private var daysHitCalories: Int { daysHitGoal(keyPath: \.cal, goal: nutritionData.calorieGoal) }
    private var daysHitProtein: Int { daysHitGoal(keyPath: \.protein, goal: nutritionData.proteinGoal) }
    private var daysHitCarbs: Int { daysHitGoal(keyPath: \.carbs, goal: nutritionData.carbGoal) }
    private var daysHitFat: Int { daysHitGoal(keyPath: \.fat, goal: nutritionData.fatGoal) }
    private var daysHitWater: Int { daysHitGoal(keyPath: \.water, goal: nutritionData.waterGoal) }

    private var avgWater: Double {
        guard daysWithData > 0 else { return 0 }
        return allSevenDays.map(\.water).reduce(0, +) / Double(daysWithData)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("This Week")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Last 7 days")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "pencil.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Text("\(nutritionData.currentLoggingStreak) day logging streak")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(.blue)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .clipShape(Capsule())
            }

            Divider()

            // Macro goal hit rows
            if daysWithData > 0 {
                VStack(spacing: 10) {
                    if shows(.calories) {
                        goalHitRow(label: "Calories", days: daysHitCalories, total: totalDaysInWeek, color: .orange)
                    }
                    if shows(.protein) {
                        goalHitRow(label: "Protein", days: daysHitProtein, total: totalDaysInWeek, color: .green)
                    }
                    if shows(.carbs) {
                        goalHitRow(label: "Carbs", days: daysHitCarbs, total: totalDaysInWeek, color: .blue)
                    }
                    if shows(.fat) {
                        goalHitRow(label: "Fat", days: daysHitFat, total: totalDaysInWeek, color: .yellow)
                    }
                    if shows(.hydration) {
                        goalHitRow(label: "Hydration", days: daysHitWater, total: totalDaysInWeek, color: iceBlue)
                    }
                }

                Divider()

                // Averages row
                VStack(alignment: .leading, spacing: 6) {
                    Text("Daily averages this week")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)

                    HStack(spacing: 0) {
                        if shows(.calories) {
                            avgPill(value: "\(Int(avgCalories()))", unit: "kcal", color: .orange)
                        }
                        if shows(.protein) {
                            let avg = allSevenDays.map(\.protein).reduce(0,+) / Double(max(daysWithData,1))
                            avgPill(value: "\(Int(avg))g", unit: "protein", color: .green)
                        }
                        if shows(.carbs) {
                            let avg = allSevenDays.map(\.carbs).reduce(0,+) / Double(max(daysWithData,1))
                            avgPill(value: "\(Int(avg))g", unit: "carbs", color: .blue)
                        }
                        if shows(.fat) {
                            let avg = allSevenDays.map(\.fat).reduce(0,+) / Double(max(daysWithData,1))
                            avgPill(value: "\(Int(avg))g", unit: "fat", color: .yellow)
                        }
                        if shows(.hydration) {
                            avgPill(value: "\(Int(avgWater))oz", unit: "water", color: iceBlue)
                        }
                        Spacer()
                    }
                }
            } else {
                Text("No data yet for this week. Start logging to see your summary!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
        )
    }

    func goalHitRow(label: String, days: Int, total: Int, color: Color) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .frame(width: 72, alignment: .leading)

            // Mini dot indicators for each day
            HStack(spacing: 4) {
                ForEach(0..<totalDaysInWeek, id: \.self) { i in
                    let allDays = allSevenDays
                    let met: Bool = {
                        switch label {
                        case "Calories": return i < allDays.count && allDays[i].cal >= nutritionData.calorieGoal
                        case "Protein": return i < allDays.count && allDays[i].protein >= nutritionData.proteinGoal
                        case "Carbs": return i < allDays.count && allDays[i].carbs >= nutritionData.carbGoal
                        case "Fat": return i < allDays.count && allDays[i].fat >= nutritionData.fatGoal
                        case "Hydration": return i < allDays.count && allDays[i].water >= nutritionData.waterGoal
                        default: return false
                        }
                    }()
                    Circle()
                        .fill(met ? color : Color(.tertiarySystemFill))
                        .frame(width: 10, height: 10)
                }
            }

            Spacer()

            Text("\(days)/\(total) days")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(days == total ? color : .primary)
                .monospacedDigit()
        }
    }

    func avgPill(value: String, unit: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(unit)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(color.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .padding(.trailing, 6)
    }
}

extension NutritionData {
    var calorieStreak: Int {
        nutrientStreak(for: "calories")
    }

    var proteinStreak: Int {
        nutrientStreak(for: "protein")
    }

    var carbStreak: Int {
        nutrientStreak(for: "carbs")
    }

    var fatStreak: Int {
        nutrientStreak(for: "fat")
    }

    private func nutrientStreak(for nutrient: String) -> Int {
        let calendar = Calendar.current
        let goalValue: Double = switch nutrient.lowercased() {
        case "calories": calorieGoal
        case "protein": proteinGoal
        case "carbs": carbGoal
        case "fat": fatGoal
        default: 0
        }
        guard goalValue > 0 else { return 0 }

        // Check today separately so a new day doesn't immediately break the streak
        let todayTotal: Double = switch nutrient.lowercased() {
        case "calories": calories
        case "protein": protein
        case "carbs": carbohydrates
        case "fat": fat
        default: 0
        }
        let todayMet = todayTotal >= goalValue

        // Count consecutive completed days starting from yesterday using pastTotals snapshots
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        var streak = 0
        var checkDate = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()

        while true {
            let key = formatter.string(from: checkDate)
            if let snapshot = pastTotals[key] {
                let val: Double = switch nutrient.lowercased() {
                case "calories": snapshot.calories
                case "protein": snapshot.protein
                case "carbs": snapshot.carbohydrates
                case "fat": snapshot.fat
                default: 0
                }
                if val >= goalValue {
                    streak += 1
                } else {
                    break
                }
            } else {
                break
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = previous
        }

        // Add today if target is met
        if todayMet { streak += 1 }

        return streak
    }

    // todayTotal: pass the dashboard's accurate running total for "Today" period.
    // For Week/Month it's unused — those periods still use foodHistory directly.
    func getDataPoints(for nutrient: String, period: String, todayTotal: Double = 0) -> [DataPoint] {
        let calendar = Calendar.current
        let now = Date()

        switch period {
        case "Today":
            let startDate = calendar.startOfDay(for: now)

            // Define meal buckets
            let buckets: [(label: String, range: ClosedRange<Int>)] = [
                ("Breakfast", 5 ... 11),
                ("Lunch", 12 ... 16),
                ("Dinner", 17 ... 21),
                ("Late Night", 22 ... 23),
            ]

            var points: [DataPoint] = []

            // Build raw bucket amounts from foodHistory (used only for proportional distribution)
            for bucket in buckets {
                let foodsInBucket = foodHistory.filter {
                    let hour = calendar.component(.hour, from: $0.timestamp)
                    let inToday = $0.timestamp >= startDate && $0.timestamp <= now
                    return inToday && bucket.range.contains(hour)
                }
                points.append(
                    DataPoint(timeLabel: bucket.label, amount: sumNutrient(foodsInBucket, nutrient: nutrient))
                )
            }

            // Handle Late Night early hours (0am–4am)
            let lateNightFoods = foodHistory.filter {
                let hour = calendar.component(.hour, from: $0.timestamp)
                let inToday = $0.timestamp >= startDate && $0.timestamp <= now
                return inToday && (0 ... 4).contains(hour)
            }

            if let lateNightIndex = points.firstIndex(where: { $0.timeLabel == "Late Night" }) {
                points[lateNightIndex].amount += sumNutrient(lateNightFoods, nutrient: nutrient)
            }

            // Scale bucket amounts so they sum to the accurate dashboard total.
            // This preserves the meal-time shape while matching the dashboard exactly.
            let rawSum = points.reduce(0) { $0 + $1.amount }
            if rawSum > 0 {
                let scale = todayTotal / rawSum
                for i in points.indices {
                    points[i].amount *= scale
                }
            } else if todayTotal > 0 {
                // No foodHistory timestamps yet but dashboard has a total —
                // put everything in the current meal bucket
                let currentHour = calendar.component(.hour, from: now)
                let currentBucket: String
                if (5 ... 11).contains(currentHour) { currentBucket = "Breakfast" }
                else if (12 ... 16).contains(currentHour) { currentBucket = "Lunch" }
                else if (17 ... 21).contains(currentHour) { currentBucket = "Dinner" }
                else { currentBucket = "Late Night" }

                if let idx = points.firstIndex(where: { $0.timeLabel == currentBucket }) {
                    points[idx].amount = todayTotal
                }
            }

            // Rotate array so current bucket is rightmost
            let currentHour = calendar.component(.hour, from: now)
            var rotationIndex = 0
            if (5 ... 11).contains(currentHour) { rotationIndex = 0 }
            else if (12 ... 16).contains(currentHour) { rotationIndex = 1 }
            else if (17 ... 21).contains(currentHour) { rotationIndex = 2 }
            else { rotationIndex = 3 }

            points = Array(points[(rotationIndex + 1)...]) + Array(points[0 ... rotationIndex])

            return points

        case "Week":
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            var points: [DataPoint] = []
            for i in 0 ..< 7 {
                if let day = calendar.date(byAdding: .day, value: -i, to: now) {
                    let key = formatter.string(from: day)
                    let weekday = calendar.weekdaySymbols[calendar.component(.weekday, from: day) - 1]
                    if i == 0 {
                        // today — use live dashboard total
                        let todayVal: Double = switch nutrient.lowercased() {
                        case "calories": calories
                        case "protein": protein
                        case "carbs": carbohydrates
                        case "fat": fat
                        default: 0
                        }
                        points.append(DataPoint(timeLabel: weekday, amount: todayVal))
                    } else if let snapshot = pastTotals[key] {
                        let val: Double = switch nutrient.lowercased() {
                        case "calories": snapshot.calories
                        case "protein": snapshot.protein
                        case "carbs": snapshot.carbohydrates
                        case "fat": snapshot.fat
                        default: 0
                        }
                        points.append(DataPoint(timeLabel: weekday, amount: val))
                    } else {
                        points.append(DataPoint(timeLabel: weekday, amount: 0))
                    }
                }
            }
            return points.reversed()

        case "Month":
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            var points: [DataPoint] = []

            for weekIndex in 0 ..< 4 {
                let startOffset = -7 * (3 - weekIndex)
                if let weekStart = calendar.date(byAdding: .day, value: startOffset, to: calendar.startOfDay(for: now)),
                   let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart)
                {
                    var weekTotal: Double = 0
                    var checkDate = weekStart
                    while checkDate <= weekEnd {
                        let key = formatter.string(from: checkDate)
                        if calendar.isDateInToday(checkDate) {
                            let todayVal: Double = switch nutrient.lowercased() {
                            case "calories": calories
                            case "protein": protein
                            case "carbs": carbohydrates
                            case "fat": fat
                            default: 0
                            }
                            weekTotal += todayVal
                        } else if let snapshot = pastTotals[key] {
                            let val: Double = switch nutrient.lowercased() {
                            case "calories": snapshot.calories
                            case "protein": snapshot.protein
                            case "carbs": snapshot.carbohydrates
                            case "fat": snapshot.fat
                            default: 0
                            }
                            weekTotal += val
                        }
                        checkDate = calendar.date(byAdding: .day, value: 1, to: checkDate) ?? checkDate.addingTimeInterval(86400)
                    }
                    points.append(DataPoint(timeLabel: "Week \(weekIndex + 1)", amount: weekTotal))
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
                .compactMap(\.value.first)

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

    // MARK: - Water Streak & Data Points

    var waterStreak: Int {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let goal = waterGoal

        let todayMet = waterOz >= goal
        var streak = 0
        let calendar = Calendar.current
        var checkDate = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()

        while true {
            let key = formatter.string(from: checkDate)
            if let snapshot = pastTotals[key], snapshot.waterOz >= goal {
                streak += 1
            } else {
                break
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = previous
        }

        if todayMet { streak += 1 }
        return streak
    }

    func getWaterDataPoints(period: String) -> [DataPoint] {
        let calendar = Calendar.current
        let now = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        switch period {
        case "Today":
            let startDate = calendar.startOfDay(for: now)
            let buckets: [(label: String, range: ClosedRange<Int>)] = [
                ("Breakfast", 5...11),
                ("Lunch", 12...16),
                ("Dinner", 17...21),
                ("Late Night", 22...23),
            ]
            // Water doesn't have time-of-day data so show total in current bucket
            let currentHour = calendar.component(.hour, from: now)
            var rotationIndex = 0
            if (5...11).contains(currentHour) { rotationIndex = 0 }
            else if (12...16).contains(currentHour) { rotationIndex = 1 }
            else if (17...21).contains(currentHour) { rotationIndex = 2 }
            else { rotationIndex = 3 }

            var points = buckets.map { DataPoint(timeLabel: $0.label, amount: 0) }
            points[rotationIndex].amount = waterOz
            points = Array(points[(rotationIndex + 1)...]) + Array(points[0...rotationIndex])
            return points

        case "Week":
            var points: [DataPoint] = []
            for i in 0..<7 {
                if let day = calendar.date(byAdding: .day, value: -i, to: now) {
                    let weekday = calendar.weekdaySymbols[calendar.component(.weekday, from: day) - 1]
                    if i == 0 {
                        points.append(DataPoint(timeLabel: weekday, amount: waterOz))
                    } else {
                        let key = formatter.string(from: day)
                        let val = pastTotals[key].map { Double($0.waterOz) } ?? 0
                        points.append(DataPoint(timeLabel: weekday, amount: val))
                    }
                }
            }
            return points.reversed()

        case "Month":
            var points: [DataPoint] = []
            for weekIndex in 0..<4 {
                let startOffset = -7 * (3 - weekIndex)
                if let weekStart = calendar.date(byAdding: .day, value: startOffset, to: calendar.startOfDay(for: now)),
                   let weekEnd = calendar.date(byAdding: .day, value: 6, to: weekStart) {
                    var weekTotal: Double = 0
                    var checkDate = weekStart
                    while checkDate <= weekEnd {
                        let key = formatter.string(from: checkDate)
                        if calendar.isDateInToday(checkDate) {
                            weekTotal += waterOz
                        } else if let snapshot = pastTotals[key] {
                            weekTotal += Double(snapshot.waterOz)
                        }
                        checkDate = calendar.date(byAdding: .day, value: 1, to: checkDate) ?? checkDate.addingTimeInterval(86400)
                    }
                    points.append(DataPoint(timeLabel: "Week \(weekIndex + 1)", amount: weekTotal))
                }
            }
            return points

        default:
            return []
        }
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

    /// increments nutrition streak if user hits all their targets for the day (≥ 100% of each goal)
    var allMacrosStreak: Int {
        let calendar = Calendar.current

        func allMet(for foods: [LoggedFood]) -> Bool {
            guard calorieGoal > 0, proteinGoal > 0, carbGoal > 0, fatGoal > 0 else { return false }
            return sumNutrient(foods, nutrient: "calories") >= calorieGoal
                && sumNutrient(foods, nutrient: "protein") >= proteinGoal
                && sumNutrient(foods, nutrient: "carbs") >= carbGoal
                && sumNutrient(foods, nutrient: "fat") >= fatGoal
        }

        // Use dashboard totals for today (accurate, includes servings)
        let todayMet = calorieGoal > 0 && proteinGoal > 0 && carbGoal > 0 && fatGoal > 0
            && calories >= calorieGoal
            && protein >= proteinGoal
            && carbohydrates >= carbGoal
            && fat >= fatGoal

        // Count consecutive completed days starting from yesterday using pastTotals snapshots
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        var streak = 0
        var checkDate = calendar.date(byAdding: .day, value: -1, to: Date()) ?? Date()

        while true {
            let key = formatter.string(from: checkDate)
            if let snapshot = pastTotals[key] {
                let snapshotAllMet = calorieGoal > 0 && proteinGoal > 0 && carbGoal > 0 && fatGoal > 0
                    && snapshot.calories >= calorieGoal
                    && snapshot.protein >= proteinGoal
                    && snapshot.carbohydrates >= carbGoal
                    && snapshot.fat >= fatGoal
                if snapshotAllMet {
                    streak += 1
                } else {
                    break
                }
            } else {
                break
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = previous
        }

        // Add today if all targets are met
        if todayMet { streak += 1 }

        return streak
    }
}
