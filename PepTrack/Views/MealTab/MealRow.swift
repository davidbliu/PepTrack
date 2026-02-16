//
//  MealRow.swift
//  PepTrack
//
//  Created by UCSC on 2/1/26.
//

import SwiftUI
import Combine

// Display a meal in a nice simply row
struct MealRow: View {
    let meal: Meal
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(meal.name)
                .font(.headline)
            
            HStack(spacing: 12) {
                Label("\(Int(meal.totalCalories))", systemImage: "flame.fill")
                    .font(.caption)
                    .foregroundColor(.orange)
                Label("\(Int(meal.totalProtein))g", systemImage: "p.circle.fill")
                    .font(.caption)
                    .foregroundColor(.green)
                Label("\(Int(meal.totalCarbs))g", systemImage: "c.circle.fill")
                    .font(.caption)
                    .foregroundColor(.blue)
                Label("\(Int(meal.totalFat))g", systemImage: "f.circle.fill")
                    .font(.caption)
                    .foregroundColor(.yellow)
            }
            
            Text("\(meal.foodsWithServings.count) item\(meal.foodsWithServings.count == 1 ? "" : "s")")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}
