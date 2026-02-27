//
//  GoalOverviewCard.swift
//  PepTrack
//
//  Created by lauren liu on 2/19/26.
//

import SwiftUI

struct GoalOverviewCard: View {
    @ObservedObject var nutritionData: NutritionData
    let onboardingData: OnboardingData?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            keyValueRow(
                title: "Goal",
                value: onboardingData?.goal.rawValue ?? "Not set"
            )

            if let onboardingData, hasAnyWeight {
                let unit = (onboardingData.weightUnit ?? .lb).displayName

                if let current = onboardingData.currentWeight {
                    keyValueRow(
                        title: "Current weight",
                        value: "\(format1(current)) \(unit)"
                    )
                }

                if let goal = onboardingData.goalWeight {
                    keyValueRow(
                        title: "Goal weight",
                        value: "\(format1(goal)) \(unit)"
                    )
                }
            }

            Divider()

            targetsSection
        }
        .padding()
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var header: some View {
        HStack {
            Text("Goal Overview")
                .font(.headline)

            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(.tertiary)
        }
    }

    private var hasAnyWeight: Bool {
        guard let onboardingData else { return false }
        return onboardingData.currentWeight != nil || onboardingData.goalWeight != nil
    }

    private var targetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Targets")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)

                Text("\(format0(nutritionData.calorieGoal))")
                    .font(.title3)
                    .fontWeight(.semibold)

                Text("kcal")
                    .foregroundStyle(.secondary)

                Spacer()
            }

            HStack(spacing: 10) {
                MacroChip(title: "Protein", value: "\(format0(nutritionData.proteinGoal))g", tint: .green)
                MacroChip(title: "Carbs", value: "\(format0(nutritionData.carbGoal))g", tint: .blue)
                MacroChip(title: "Fat", value: "\(format0(nutritionData.fatGoal))g", tint: .yellow)
            }
        }
    }

    private func keyValueRow(title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
        }
    }

    private func format0(_ v: Double) -> String {
        String(format: "%.0f", v)
    }

    private func format1(_ v: Double) -> String {
        if v == floor(v) {
            return String(format: "%.0f", v)
        }
        return String(format: "%.1f", v)
    }
}

private struct MacroChip: View {
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.14))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
