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

            VStack(alignment: .leading, spacing: 4) {
                Text(onboardingData?.goal.rawValue ?? "Not set")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                if let weightLine = weightSummaryLine {
                    Text(weightLine)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            targetsLine
                .font(.caption)
        }
        .padding()
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text("Goal Overview")
                .font(.headline)

            Spacer()

            Image(systemName: "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
    }

    private var weightSummaryLine: String? {
        guard let onboardingData else { return nil }
        let unit = (onboardingData.weightUnit ?? .lb).displayName
        let current = onboardingData.currentWeight
        let goal = onboardingData.goalWeight

        if current == nil && goal == nil { return nil }

        if let current, let goal {
            return "\(format1(current)) → \(format1(goal)) \(unit)"
        } else if let current {
            return "\(format1(current)) \(unit)"
        } else if let goal {
            return "Goal: \(format1(goal)) \(unit)"
        }
        return nil
    }

    private var targetsLine: some View {
        let cal = format0(nutritionData.calorieGoal)
        let p = format0(nutritionData.proteinGoal)
        let c = format0(nutritionData.carbGoal)
        let f = format0(nutritionData.fatGoal)

        return HStack(spacing: 8) {
            coloredPill(text: "🔥 \(cal) kcal", tint: .orange)
            coloredPill(text: "P \(p)g", tint: .green)
            coloredPill(text: "C \(c)g", tint: .blue)
            coloredPill(text: "F \(f)g", tint: .yellow)
        }
    }

    private func coloredPill(text: String, tint: Color) -> some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(tint.opacity(0.14))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(tint.opacity(0.18), lineWidth: 1)
            )
    }

    private func format0(_ v: Double) -> String {
        String(format: "%.0f", v)
    }

    private func format1(_ v: Double) -> String {
        if v == floor(v) { return String(format: "%.0f", v) }
        return String(format: "%.1f", v)
    }
}
