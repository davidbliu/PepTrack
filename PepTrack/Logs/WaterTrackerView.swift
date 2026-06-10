//
//  WaterTrackerView.swift
//  PepTrack
//
//  Created by lauren liu on 3/19/26.
//

import SwiftUI

struct WaterTrackerView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @Environment(\.dismiss) var dismiss

    @State private var customAmount: String = ""
    @FocusState private var customFieldFocused: Bool

    private let iceBlue = Color(red: 0.35, green: 0.72, blue: 1.0)
    private var goal: Double { nutritionData.waterGoal }
    private var current: Double { nutritionData.waterOz }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    progressHero
                    quickAddSection
                    customSection
                    if current > 0 {
                        removeSection
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Log Water")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Progress Hero

    var progressHero: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(iceBlue.opacity(0.2), lineWidth: 12)
                    .frame(width: 140, height: 140)

                Circle()
                    .trim(from: 0, to: min(current / goal, 1.0))
                    .stroke(
                        LinearGradient(
                            colors: [iceBlue, iceBlue.opacity(0.55)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 140, height: 140)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.4, dampingFraction: 0.75), value: current)

                VStack(spacing: 2) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(iceBlue)

                    Text("\(Int(current))")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                        .animation(.spring(response: 0.3), value: current)

                    Text("of \(Int(goal)) oz")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if current >= goal {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Goal reached!")
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                }
                .font(.subheadline)
            } else {
                let remaining = goal - current
                Text("\(Int(remaining)) oz to go")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    // MARK: - Quick Add

    var quickAddSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick add")
                .font(.headline)
                .foregroundStyle(.primary)

            HStack(spacing: 12) {
                quickAddButton(oz: 8, label: "+8 oz")
                quickAddButton(oz: 16, label: "+16 oz")
                quickAddButton(oz: 32, label: "+32 oz")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    func quickAddButton(oz: Double, label: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                nutritionData.addWater(oz: oz)
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: "drop.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(iceBlue)
                Text(label)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(iceBlue.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Custom Amount

    var customSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Custom amount")
                .font(.headline)
                .foregroundStyle(.primary)

            HStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "drop")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(iceBlue)
                    TextField("Amount in oz", text: $customAmount)
                        .keyboardType(.decimalPad)
                        .focused($customFieldFocused)
                    if !customAmount.isEmpty {
                        Text("oz")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(customFieldFocused ? iceBlue.opacity(0.6) : Color(.separator).opacity(0.25), lineWidth: 1)
                )

                Button {
                    if let amount = Double(customAmount), amount > 0 {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            nutritionData.addWater(oz: amount)
                        }
                        customAmount = ""
                        customFieldFocused = false
                    }
                } label: {
                    Text("Add")
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 14)
                        .background((Double(customAmount) ?? 0) > 0 ? iceBlue : iceBlue.opacity(0.4))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .disabled((Double(customAmount) ?? 0) <= 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Remove

    var removeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Remove")
                .font(.headline)
                .foregroundStyle(.primary)

            HStack(spacing: 12) {
                removeButton(oz: 8, label: "-8 oz")
                removeButton(oz: 16, label: "-16 oz")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    func removeButton(oz: Double, label: String) -> some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                nutritionData.removeWater(oz: oz)
            }
        } label: {
            Text(label)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(current < oz)
        .opacity(current < oz ? 0.4 : 1.0)
    }
}

#Preview {
    WaterTrackerView()
        .environmentObject(NutritionData())
}
