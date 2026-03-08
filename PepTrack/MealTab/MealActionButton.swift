//
//  MealActionButton.swift
//  PepTrack
//

import SwiftUI

/// Shared action button style used across meal-related views.
struct MealActionButton: View {
    let title: String
    let systemImage: String
    var backgroundColor: Color = .blue
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(backgroundColor)
            .cornerRadius(10)
        }
    }
}
