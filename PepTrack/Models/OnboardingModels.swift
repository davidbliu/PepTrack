//
//  OnboardingModels.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import Foundation

enum PrimaryGoal: String, CaseIterable, Codable {
    case gainWeight = "Gain weight"
    case loseWeight = "Lose weight"
    case maintainWeight = "Maintain weight"
}

enum MetricPreference: String, CaseIterable, Codable, Hashable {
    case calories = "Calories"
    case protein = "Protein"
    case carbs = "Carbs"
    case fat = "Fat"
    case hydration = "Hydration"

    static var allCases: [MetricPreference] {
        [.calories, .protein, .carbs, .fat, .hydration]
    }
}

enum WeightUnit: String, CaseIterable, Codable {
    case lb
    case kg

    var displayName: String {
        switch self {
        case .lb: "lbs"
        case .kg: "kg"
        }
    }
}

struct OnboardingData: Codable {
    var goal: PrimaryGoal
    var metrics: Set<MetricPreference>
    var weightUnit: WeightUnit?
    var currentWeight: Double?
    var goalWeight: Double?
}
