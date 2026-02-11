//
//  DashboardRingWidgets.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI

struct DashboardRingRow: View {
    let ringTitle: String
    let title: String
    let subtitle: String
    let valueText: String
    let progress: Double?

    var body: some View {
        HStack(spacing: 16) {
            RingView(progress: progress, centerTop: ringTitle, centerBottom: progress == nil ? "—" : nil)

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(valueText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(.background.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

struct DashboardMacroRingsCard: View {
    @ObservedObject var nutritionData: NutritionData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Macros")
                .font(.headline)

            let cols = [
                GridItem(.flexible(), spacing: 16),
                GridItem(.flexible(), spacing: 16)
            ]

            LazyVGrid(columns: cols, spacing: 16) {
                MacroRing(title: "Cals", value: nutritionData.calories, goal: nutritionData.calorieGoal, valueFormat: "%.0f")
                MacroRing(title: "Carbs", value: nutritionData.carbohydrates, goal: nutritionData.carbGoal, valueFormat: "%.0f")
                MacroRing(title: "Fats", value: nutritionData.fat, goal: nutritionData.fatGoal, valueFormat: "%.0f")
                MacroRing(title: "Protein", value: nutritionData.protein, goal: nutritionData.proteinGoal, valueFormat: "%.0f")
            }
        }
        .padding()
        .background(.background.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}


private struct MacroRing: View {
    let title: String
    let value: Double
    let goal: Double
    let valueFormat: String

    private var progress: Double {
        let safeGoal = max(goal, 1)
        return min(max(value / safeGoal, 0), 1)
    }

    var body: some View {
        VStack(spacing: 8) {
            RingView(progress: progress, centerTop: title, centerBottom: String(format: valueFormat, value))
                .frame(width: 74, height: 74)

            Text("/ \(String(format: valueFormat, goal))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct RingView: View {
    let progress: Double?
    let centerTop: String
    let centerBottom: String?

    var body: some View {
        ZStack {
            Circle()
                .stroke(.secondary.opacity(0.2), lineWidth: 10)

            if let progress {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(.primary, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }

            VStack(spacing: 2) {
                Text(centerTop)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if let centerBottom {
                    Text(centerBottom)
                        .font(.headline)
                        .fontWeight(.semibold)
                }
            }
        }
        .frame(width: 84, height: 84)
    }
}
