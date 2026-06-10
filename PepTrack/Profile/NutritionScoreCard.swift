//
//  NutritionScoreCard.swift
//  PepTrack
//
//  Created by lauren liu on 3/20/26.
//

import SwiftUI

struct NutritionScoreCard: View {
    let calories: Double
    let calorieGoal: Double
    let protein: Double
    let proteinGoal: Double
    let carbs: Double
    let carbGoal: Double
    let fat: Double
    let fatGoal: Double
    let waterOz: Double
    let waterGoal: Double
    let showsHydration: Bool

    // MARK: - Score calculation

    var score: Int {
        var total = 0

        // Calories — within ±10% of goal
        let calRatio = calorieGoal > 0 ? calories / calorieGoal : 0
        if calRatio >= 0.9 && calRatio <= 1.1 { total += 25 }
        else if calRatio >= 0.7 { total += 12 }

        // Protein — at or above goal
        let proRatio = proteinGoal > 0 ? protein / proteinGoal : 0
        if proRatio >= 1.0 { total += 25 }
        else if proRatio >= 0.7 { total += 12 }

        // Carbs — within ±15% of goal
        let carbRatio = carbGoal > 0 ? carbs / carbGoal : 0
        if carbRatio >= 0.85 && carbRatio <= 1.15 { total += 20 }
        else if carbRatio >= 0.6 { total += 10 }

        // Fat — within ±15% of goal
        let fatRatio = fatGoal > 0 ? fat / fatGoal : 0
        if fatRatio >= 0.85 && fatRatio <= 1.15 { total += 20 }
        else if fatRatio >= 0.6 { total += 10 }

        // Hydration — optional +10
        if showsHydration, waterGoal > 0, waterOz >= waterGoal {
            total += 10
        }

        return min(total, 100)
    }

    var tier: (label: String, color: Color) {
        switch score {
        case 90...100: return ("Perfect day",  Color(red: 0.13, green: 0.77, blue: 0.37))
        case 75..<90:  return ("Great day",    Color(red: 0.23, green: 0.51, blue: 0.96))
        case 60..<75:  return ("Good day",     Color(red: 0.08, green: 0.72, blue: 0.72))
        case 40..<60:  return ("Keep going",   Color(red: 0.96, green: 0.62, blue: 0.04))
        default:       return ("Just starting",Color(red: 0.90, green: 0.26, blue: 0.26))
        }
    }

    var subtitle: String {
        switch score {
        case 90...100: return "All goals hit today"
        case 75..<90:  return "Most goals on track"
        case 60..<75:  return "Making good progress"
        case 40..<60:  return "Log more to improve"
        default:       return "Start logging to score"
        }
    }

    private var progress: Double {
        min(Double(score) / 100.0, 1.0)
    }

    var body: some View {
        HStack(spacing: 18) {
            // Ring
            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 8)
                    .frame(width: 76, height: 76)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        tier.color,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 76, height: 76)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.8, dampingFraction: 0.75), value: score)

                VStack(spacing: 1) {
                    Text("\(score)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(tier.color)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.spring(response: 0.5), value: score)
                    Text("/100")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 76, height: 76)

            // Text
            VStack(alignment: .leading, spacing: 4) {
                Text(tier.label)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)

                // Macro dots
                HStack(spacing: 6) {
                    scoreDot(color: .orange,
                             filled: calorieGoal > 0 && (calories / calorieGoal) >= 0.9,
                             label: "Cal")
                    scoreDot(color: .green,
                             filled: proteinGoal > 0 && protein >= proteinGoal,
                             label: "Pro")
                    scoreDot(color: .blue,
                             filled: carbGoal > 0 && (carbs / carbGoal) >= 0.85,
                             label: "Carbs")
                    scoreDot(color: .yellow,
                             filled: fatGoal > 0 && (fat / fatGoal) >= 0.85,
                             label: "Fat")
                    if showsHydration {
                        scoreDot(color: Color(red: 0.35, green: 0.72, blue: 1.0),
                                 filled: waterGoal > 0 && waterOz >= waterGoal,
                                 label: "Hyd")
                    }
                }
                .padding(.top, 2)
            }

            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
        )
    }

    func scoreDot(color: Color, filled: Bool, label: String) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(filled ? color : Color(.tertiarySystemFill))
                .frame(width: 8, height: 8)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(filled ? color : Color(.tertiaryLabel))
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        NutritionScoreCard(
            calories: 1650, calorieGoal: 1700,
            protein: 135, proteinGoal: 130,
            carbs: 195, carbGoal: 200,
            fat: 58, fatGoal: 60,
            waterOz: 64, waterGoal: 64,
            showsHydration: true
        )
        NutritionScoreCard(
            calories: 900, calorieGoal: 1700,
            protein: 65, proteinGoal: 130,
            carbs: 120, carbGoal: 200,
            fat: 30, fatGoal: 60,
            waterOz: 32, waterGoal: 64,
            showsHydration: true
        )
        NutritionScoreCard(
            calories: 200, calorieGoal: 1700,
            protein: 10, proteinGoal: 130,
            carbs: 20, carbGoal: 200,
            fat: 5, fatGoal: 60,
            waterOz: 0, waterGoal: 64,
            showsHydration: true
        )
    }
    .padding()
}
