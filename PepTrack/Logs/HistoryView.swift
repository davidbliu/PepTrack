//
//  HistoryView.swift
//  PepTrack
//
//  Created by lauren liu on 3/19/26.
//

import FirebaseAuth
import FirebaseFirestore
import SwiftUI

// MARK: - History Day Model

struct HistoryDay: Identifiable {
    let id: String // yyyy-MM-dd
    let date: Date
    let totals: PastDayTotals
    var foods: [LoggedFood]? = nil // nil = not yet loaded, [] = loaded but empty
    var isLoadingFoods: Bool = false
}

// MARK: - HistoryView

struct HistoryView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss

    @State private var days: [HistoryDay] = []
    @State private var expandedDayId: String? = nil
    @State private var isLoading = true

    private var onboardingDataKey: String {
        let uid = Auth.auth().currentUser?.uid ?? "unknown"
        return "onboardingData.\(uid)"
    }

    private var onboardingData: OnboardingData? {
        guard let json = UserDefaults.standard.string(forKey: onboardingDataKey),
              let data = json.data(using: .utf8)
        else { return nil }
        return try? JSONDecoder().decode(OnboardingData.self, from: data)
    }

    private func shows(_ metric: MetricPreference) -> Bool {
        let metrics = onboardingData?.metrics ?? []
        if metrics.isEmpty { return metric != .hydration }
        return metrics.contains(metric)
    }

    private let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private let displayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d"
        return f
    }()

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading history…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if days.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 48))
                            .foregroundStyle(.secondary)
                        Text("No history yet")
                            .font(.headline)
                        Text("Your past 30 days will appear here once you start logging.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(days) { day in
                                DayHistoryCard(
                                    day: day,
                                    isExpanded: expandedDayId == day.id,
                                    displayFormatter: displayFormatter,
                                    showsHydration: shows(.hydration),
                                    calorieGoal: nutritionData.calorieGoal,
                                    proteinGoal: nutritionData.proteinGoal,
                                    carbGoal: nutritionData.carbGoal,
                                    fatGoal: nutritionData.fatGoal,
                                    waterGoal: nutritionData.waterGoal,
                                    onTap: {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                            if expandedDayId == day.id {
                                                expandedDayId = nil
                                            } else {
                                                expandedDayId = day.id
                                                loadFoodsIfNeeded(for: day.id)
                                            }
                                        }
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 8)
                        .padding(.bottom, 32)
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .onChange(of: nutritionData.pastTotals.count) { _, _ in
            buildDays()
        }
        .task {
            // Always fetch directly from Firestore when History opens
            await loadHistoryDirectly()
            isLoading = false
        }
    }

    // MARK: - Build days from pastTotals

    private func buildDays() {
        let calendar = Calendar.current
        let today = Date()
        var result: [HistoryDay] = []

        for i in 1...90 {
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { continue }
            let key = formatter.string(from: date)
            guard let totals = nutritionData.pastTotals[key] else { continue }
            result.append(HistoryDay(id: key, date: date, totals: totals))
        }

        days = result
    }

    // MARK: - Load directly from Firestore (bypasses pastTotals cache)

    private func loadHistoryDirectly() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        let calendar = Calendar.current
        let today = Date()
        var dateKeys: [String] = []

        for i in 1...90 {
            if let date = calendar.date(byAdding: .day, value: -i, to: today) {
                dateKeys.append(formatter.string(from: date))
            }
        }

        // Firestore whereIn limit is 30 per query — batch into chunks
        let chunks = stride(from: 0, to: dateKeys.count, by: 30).map {
            Array(dateKeys[$0..<min($0 + 30, dateKeys.count)])
        }

        var fetched: [String: PastDayTotals] = [:]

        for chunk in chunks {
            guard !chunk.isEmpty else { continue }
            do {
                let snapshot = try await Firestore.firestore()
                    .collection("users")
                    .document(uid)
                    .collection("dailyTotals")
                    .whereField(FieldPath.documentID(), in: chunk)
                    .getDocuments()

                for doc in snapshot.documents {
                    let data = doc.data()
                    let key = doc.documentID

                    func readDouble(_ k: String) -> Double {
                        if let v = data[k] as? Double { return v }
                        if let v = data[k] as? Int { return Double(v) }
                        return 0
                    }

                    fetched[key] = PastDayTotals(
                        calories: readDouble("calories"),
                        protein: readDouble("protein"),
                        carbohydrates: readDouble("carbohydrates"),
                        fat: readDouble("fat"),
                        waterOz: readDouble("waterOz")
                    )
                }
            } catch {
                print("DEBUG HistoryView: Failed to load chunk - \(error.localizedDescription)")
            }
        }

        // Merge into nutritionData.pastTotals and rebuild days
        await MainActor.run {
            for (key, value) in fetched {
                nutritionData.pastTotals[key] = value
            }
            buildDays()
        }
    }

    // MARK: - Load foods on demand

    private func loadFoodsIfNeeded(for dayId: String) {
        guard let index = days.firstIndex(where: { $0.id == dayId }) else { return }
        guard days[index].foods == nil, !days[index].isLoadingFoods else { return }

        days[index].isLoadingFoods = true

        guard let uid = Auth.auth().currentUser?.uid else {
            days[index].foods = []
            days[index].isLoadingFoods = false
            return
        }

        guard let date = formatter.date(from: dayId) else {
            days[index].foods = []
            days[index].isLoadingFoods = false
            return
        }

        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: date)
        guard let endOfDay = calendar.date(byAdding: .day, value: 1, to: startOfDay) else {
            days[index].foods = []
            days[index].isLoadingFoods = false
            return
        }

        let startTimestamp = Timestamp(date: startOfDay)
        let endTimestamp = Timestamp(date: endOfDay)

        Task {
            do {
                let snapshot = try await Firestore.firestore()
                    .collection("users")
                    .document(uid)
                    .collection("foodHistory")
                    .whereField("timestamp", isGreaterThanOrEqualTo: startTimestamp)
                    .whereField("timestamp", isLessThan: endTimestamp)
                    .order(by: "timestamp", descending: false)
                    .getDocuments()

                let items: [LoggedFood] = snapshot.documents.compactMap { doc -> LoggedFood? in
                    let data = doc.data()
                    guard
                        let ts = (data["timestamp"] as? Timestamp)?.dateValue(),
                        let idString = data["id"] as? String,
                        let uuid = UUID(uuidString: idString),
                        let foodData = data["foodData"] as? Data,
                        let food = try? JSONDecoder().decode(Food.self, from: foodData)
                    else { return nil }
                    return LoggedFood(id: uuid, food: food, timestamp: ts)
                }

                await MainActor.run {
                    if let idx = self.days.firstIndex(where: { $0.id == dayId }) {
                        self.days[idx].foods = items
                        self.days[idx].isLoadingFoods = false
                    }
                }
            } catch {
                await MainActor.run {
                    if let idx = self.days.firstIndex(where: { $0.id == dayId }) {
                        self.days[idx].foods = []
                        self.days[idx].isLoadingFoods = false
                    }
                }
                print("DEBUG: Failed to load foods for \(dayId): \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Day History Card

struct DayHistoryCard: View {
    let day: HistoryDay
    let isExpanded: Bool
    let displayFormatter: DateFormatter
    let showsHydration: Bool
    let calorieGoal: Double
    let proteinGoal: Double
    let carbGoal: Double
    let fatGoal: Double
    let waterGoal: Double
    let onTap: () -> Void

    private let iceBlue = Color(red: 0.35, green: 0.72, blue: 1.0)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header row — always visible
            Button(action: onTap) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(displayFormatter.string(from: day.date))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundStyle(.primary)

                        // Calorie summary line
                        let cal = Int(day.totals.calories)
                        Text("\(cal) kcal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    // Macro dot indicators
                    HStack(spacing: 6) {
                        macroDot(value: day.totals.calories, goal: calorieGoal, color: .orange)
                        macroDot(value: day.totals.protein, goal: proteinGoal, color: .green)
                        macroDot(value: day.totals.carbohydrates, goal: carbGoal, color: .blue)
                        macroDot(value: day.totals.fat, goal: fatGoal, color: .yellow)
                        if showsHydration {
                            macroDot(value: day.totals.waterOz, goal: waterGoal, color: iceBlue)
                        }
                    }

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(14)
            }
            .buttonStyle(.plain)

            // Expanded content
            if isExpanded {
                Divider()
                    .padding(.horizontal, 14)

                VStack(spacing: 12) {
                    // Macro progress bars
                    macroRow(label: "Calories", value: day.totals.calories, goal: calorieGoal, unit: "kcal", color: .orange)
                    macroRow(label: "Protein", value: day.totals.protein, goal: proteinGoal, unit: "g", color: .green)
                    macroRow(label: "Carbs", value: day.totals.carbohydrates, goal: carbGoal, unit: "g", color: .blue)
                    macroRow(label: "Fat", value: day.totals.fat, goal: fatGoal, unit: "g", color: .yellow)

                    if showsHydration {
                        macroRow(label: "Water", value: day.totals.waterOz, goal: waterGoal, unit: "oz", color: iceBlue)
                    }

                    // Foods list
                    Divider()

                    if day.isLoadingFoods {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.8)
                            Text("Loading foods…")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 4)
                    } else if let foods = day.foods, !foods.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Foods logged")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)

                            ForEach(foods) { logged in
                                HStack {
                                    Text(logged.food.description ?? "Unknown food")
                                        .font(.subheadline)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Spacer()
                                    // Show calories if available
                                    if let nutrients = logged.food.foodNutrients,
                                       let calNutrient = nutrients.first(where: {
                                           let n = $0.name?.lowercased() ?? ""
                                           return n.contains("energy") || n.contains("calories")
                                       }),
                                       let cal = calNutrient.amount {
                                        Text("\(Int(cal)) kcal")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .monospacedDigit()
                                    }
                                }
                            }
                        }
                    } else if let foods = day.foods, foods.isEmpty {
                        Text("No individual food items recorded for this day.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 4)
                    }
                }
                .padding(14)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.2), lineWidth: 1)
        )
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isExpanded)
    }

    // MARK: - Helpers

    func macroDot(value: Double, goal: Double, color: Color) -> some View {
        let ratio = value / max(goal, 1)
        let met = ratio >= 0.9
        let close = ratio >= 0.6
        let dotColor: Color = met ? color : (close ? color.opacity(0.5) : Color(.tertiaryLabel))
        return Circle()
            .fill(dotColor)
            .frame(width: 8, height: 8)
    }

    func macroRow(label: String, value: Double, goal: Double, unit: String, color: Color) -> some View {
        let safeGoal = max(goal, 1)
        let progress = min(value / safeGoal, 1.0)
        let met = value >= safeGoal

        return VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(label)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(label == "Calories" ? "\(Int(value))" : String(format: "%.0f", value)) / \(label == "Calories" ? "\(Int(goal))" : String(format: "%.0f", goal)) \(unit)")
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                if met {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                        .frame(height: 5)
                    Capsule()
                        .fill(LinearGradient(
                            colors: [color.opacity(0.9), color.opacity(0.6)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                        .frame(width: geo.size.width * CGFloat(progress), height: 5)
                }
            }
            .frame(height: 5)
        }
    }
}

#Preview {
    HistoryView()
        .environmentObject(NutritionData())
}
