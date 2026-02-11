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
    case hydration = "Hydration"
    case micros = "Micros"
    case macros = "Macros"
}

struct OnboardingData: Codable {
    var goal: PrimaryGoal
    var metrics: Set<MetricPreference>
}
