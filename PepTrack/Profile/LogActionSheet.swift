//
//  LogActionSheet.swift
//  PepTrack
//
//  Created by lauren liu on 3/20/26.
//

import SwiftUI

struct LogActionSheet: View {
    @Environment(\.dismiss) var dismiss

    var onSearchFoods: () -> Void
    var onLogWater: () -> Void
    var onMyFoods: () -> Void
    var onTodaysLog: () -> Void
    var onProgress: () -> Void
    var onHistory: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section {
                    actionRow(icon: "magnifyingglass", label: "Search Foods",
                              color: Color(red: 0.99, green: 0.41, blue: 0.41)) {
                        dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onSearchFoods() }
                    }
                    actionRow(icon: "drop.fill", label: "Log Water",
                              color: Color(red: 0.35, green: 0.72, blue: 1.0)) {
                        dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onLogWater() }
                    }
                    actionRow(icon: "fork.knife", label: "My Foods & Meals",
                              color: Color(red: 0.98, green: 0.55, blue: 0.75)) {
                        dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onMyFoods() }
                    }
                } header: {
                    Text("Log")
                }

                Section {
                    actionRow(icon: "list.bullet.rectangle", label: "Today's Log",
                              color: Color(red: 0.43, green: 0.91, blue: 0.72)) {
                        dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onTodaysLog() }
                    }
                    actionRow(icon: "chart.bar.fill", label: "Progress",
                              color: Color(red: 0.99, green: 0.73, blue: 0.45)) {
                        dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onProgress() }
                    }
                    actionRow(icon: "calendar.badge.clock", label: "History",
                              color: Color(red: 0.85, green: 0.71, blue: 1.0)) {
                        dismiss(); DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onHistory() }
                    }
                } header: {
                    Text("View")
                }
            }
            .navigationTitle("Actions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color(.systemGroupedBackground))
    }

    func actionRow(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(color.opacity(0.15))
                        .frame(width: 38, height: 38)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(color)
                }
                Text(label)
                    .font(.body)
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
