//
//  TodaysLogView.swift
//  PepTrack
//
//  Created by lauren liu on 3/2/26.
//

import SwiftUI

struct TodaysLogView: View {
    @ObservedObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss

    private var todaysFoods: [LoggedFood] {
        let calendar = Calendar.current
        return nutritionData.foodHistory.filter {
            calendar.isDateInToday($0.timestamp)
        }
    }

    private func nutrientValue(_ food: Food, matching keywords: [String]) -> Double {
        food.foodNutrients?
            .first(where: { n in keywords.contains(where: { n.name?.lowercased().contains($0) ?? false }) })?
            .amount ?? 0
    }

    var body: some View {
        NavigationStack {
            Group {
                if todaysFoods.isEmpty {
                    emptyState
                } else {
                    logList
                }
            }
            .navigationTitle("Today's Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .background(Color(.systemGroupedBackground))
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "fork.knife.circle")
                .font(.system(size: 60))
                .foregroundStyle(.secondary)
            Text("Nothing logged yet")
                .font(.title3)
                .fontWeight(.semibold)
            Text("Search for foods to start tracking your day.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var logList: some View {
        ScrollView {
            VStack(spacing: 14) {
                totalsCard
                foodsCard
            }
            .padding(.horizontal)
            .padding(.top, 12)
            .padding(.bottom, 28)
        }
    }

    private var totalsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today's Totals")
                .font(.headline)

            HStack(spacing: 0) {
                totalPill(label: "Calories", value: nutritionData.calories, unit: "", color: .orange)
                Divider().frame(height: 32)
                totalPill(label: "Protein", value: nutritionData.protein, unit: "g", color: .green)
                Divider().frame(height: 32)
                totalPill(label: "Carbs", value: nutritionData.carbohydrates, unit: "g", color: .blue)
                Divider().frame(height: 32)
                totalPill(label: "Fat", value: nutritionData.fat, unit: "g", color: .yellow)
            }
            .padding(.vertical, 4)
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color(.separator).opacity(0.2), lineWidth: 1)
        )
    }

    private func totalPill(label: String, value: Double, unit: String, color: Color) -> some View {
        VStack(spacing: 3) {
            Text("\(Int(value))\(unit)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var foodsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("\(todaysFoods.count) item\(todaysFoods.count == 1 ? "" : "s") logged")
                .font(.headline)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)

            Divider()

            ForEach(Array(todaysFoods.enumerated()), id: \.element.id) { index, loggedFood in
                foodRow(loggedFood)

                if index < todaysFoods.count - 1 {
                    Divider().padding(.leading, 16)
                }
            }

            Spacer(minLength: 4)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color(.separator).opacity(0.2), lineWidth: 1)
        )
    }

    private func foodRow(_ loggedFood: LoggedFood) -> some View {
        let food = loggedFood.food
        let calories = nutrientValue(food, matching: ["energy", "calories"])
        let protein  = nutrientValue(food, matching: ["protein"])
        let carbs    = nutrientValue(food, matching: ["carbohydrate"])
        let fat      = nutrientValue(food, matching: ["total lipid"])

        let timeString: String = {
            let f = DateFormatter()
            f.dateFormat = "h:mm a"
            return f.string(from: loggedFood.timestamp)
        }()

        return VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                Text(food.description ?? "Unknown Food")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(2)
                Text(timeString)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                macroChip(value: calories, unit: "", label: "Cal", color: .orange)
                macroChip(value: protein, unit: "g", label: "P", color: .green)
                macroChip(value: carbs, unit: "g", label: "C", color: .blue)
                macroChip(value: fat, unit: "g", label: "F", color: .yellow)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func macroChip(value: Double, unit: String, label: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(color)
            Text("\(Int(value))\(unit)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}
