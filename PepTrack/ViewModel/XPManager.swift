//
//  XPManager.swift
//  PepTrack
//
//  Created by lauren liu on 3/19/26.
//

import Combine
import FirebaseAuth
import SwiftUI

// MARK: - Level Definition

struct XPLevel {
    let level: Int
    let name: String
    let xpRequired: Int
    let color: Color
}

// MARK: - XPManager

class XPManager: ObservableObject {
    @Published private(set) var totalXP: Int = 0
    @Published var showXPAnimation: Bool = false
    @Published private(set) var lastAwardedXP: Int = 0
    @Published var showLevelUpAnimation: Bool = false
    @Published private(set) var levelUpName: String = ""
    @Published private(set) var levelUpNumber: Int = 0
    @Published private(set) var levelUpColor: Color = .gray
    @Published private(set) var hasPendingLevelUp: Bool = false

    // XP values
    static let xpPerTask        = 15
    static let xpAllTasksBonus  = 25
    static let xpPerMacroGoal   = 20
    static let xpAllMacrosBonus = 30
    static let xpLoggedFood     = 10

    static let levels: [XPLevel] = [
        XPLevel(level: 1,  name: "Beginner",       xpRequired: 0,    color: .gray),
        XPLevel(level: 2,  name: "Getting Started", xpRequired: 200,  color: .green),
        XPLevel(level: 3,  name: "Consistent",      xpRequired: 500,  color: .teal),
        XPLevel(level: 4,  name: "Dedicated",       xpRequired: 1000, color: .blue),
        XPLevel(level: 5,  name: "Motivated",       xpRequired: 2000, color: Color(red: 0.35, green: 0.72, blue: 1.0)),
        XPLevel(level: 6,  name: "Committed",       xpRequired: 3000, color: .purple),
        XPLevel(level: 7,  name: "Strong",          xpRequired: 4000, color: Color(red: 0.98, green: 0.55, blue: 0.75)),
        XPLevel(level: 8,  name: "Advanced",        xpRequired: 5000, color: .orange),
        XPLevel(level: 9,  name: "Elite",           xpRequired: 6000, color: .red),
        XPLevel(level: 10, name: "Champion",        xpRequired: 7000, color: Color(red: 0.85, green: 0.65, blue: 0.13)),
    ]

    // MARK: - Computed level properties

    // XP gap between each level beyond Champion
    static let xpPerInfiniteLevel = 1000

    var currentLevel: XPLevel {
        let champion = XPManager.levels.last!
        guard totalXP >= champion.xpRequired else {
            return XPManager.levels.last(where: { totalXP >= $0.xpRequired }) ?? XPManager.levels[0]
        }
        // Beyond Champion — calculate how many extra levels earned
        let extraLevels = (totalXP - champion.xpRequired) / XPManager.xpPerInfiniteLevel
        let levelNumber = champion.level + extraLevels
        let xpStart = champion.xpRequired + (extraLevels * XPManager.xpPerInfiniteLevel)
        return XPLevel(level: levelNumber, name: "Champion", xpRequired: xpStart, color: champion.color)
    }

    var nextLevel: XPLevel? {
        let current = currentLevel
        let nextXP = current.xpRequired + (current.level >= 10 ? XPManager.xpPerInfiniteLevel : (XPManager.levels.first(where: { $0.level == current.level + 1 })?.xpRequired ?? current.xpRequired + XPManager.xpPerInfiniteLevel))
        let nextName = current.level >= 10 ? "Champion" : (XPManager.levels.first(where: { $0.level == current.level + 1 })?.name ?? "Champion")
        let nextColor = current.level >= 10 ? currentLevel.color : (XPManager.levels.first(where: { $0.level == current.level + 1 })?.color ?? currentLevel.color)
        return XPLevel(level: current.level + 1, name: nextName, xpRequired: nextXP, color: nextColor)
    }

    var progressToNextLevel: Double {
        guard let next = nextLevel else { return 1.0 }
        let current = currentLevel
        let earned = totalXP - current.xpRequired
        let needed = next.xpRequired - current.xpRequired
        guard needed > 0 else { return 1.0 }
        return min(Double(earned) / Double(needed), 1.0)
    }

    var xpIntoCurrentLevel: Int {
        totalXP - currentLevel.xpRequired
    }

    var xpNeededForNextLevel: Int {
        guard let next = nextLevel else { return 0 }
        return next.xpRequired - currentLevel.xpRequired
    }

    // MARK: - UserDefaults keys

    private var uid: String { Auth.auth().currentUser?.uid ?? "unknown" }
    private var xpKey: String { "PepTrack.XP.\(uid)" }
    private var awardedTodayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return "PepTrack.XPAwarded.\(uid).\(f.string(from: Date()))"
    }

    private var authHandle: AuthStateDidChangeListenerHandle?

    init() {
        loadXP()
        authHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self else { return }
            DispatchQueue.main.async {
                if user == nil {
                    self.totalXP = 0
                } else {
                    self.loadXP()
                }
            }
        }
    }

    deinit {
        if let handle = authHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    private func loadXP() {
        totalXP = UserDefaults.standard.integer(forKey: xpKey)
    }

    private func saveXP() {
        UserDefaults.standard.set(totalXP, forKey: xpKey)
    }

    // MARK: - Award XP

    func awardXP(_ amount: Int) {
        guard amount > 0 else { return }
        let levelBefore = currentLevel.level
        totalXP += amount
        saveXP()

        let levelAfter = currentLevel.level
        if levelAfter > levelBefore {
            // Level up — store it until dashboard is visible
            levelUpName = currentLevel.name
            levelUpNumber = levelAfter
            levelUpColor = currentLevel.color
            hasPendingLevelUp = true
        } else {
            lastAwardedXP = amount
            showXPAnimation = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                self.showXPAnimation = false
            }
        }
    }

    // MARK: - Already awarded today checks

    private func hasAwardedToday(_ key: String) -> Bool {
        UserDefaults.standard.bool(forKey: "\(awardedTodayKey).\(key)")
    }

    private func markAwardedToday(_ key: String) {
        UserDefaults.standard.set(true, forKey: "\(awardedTodayKey).\(key)")
    }

    // MARK: - Level up trigger

    func triggerPendingLevelUpIfNeeded() {
        guard hasPendingLevelUp else { return }
        hasPendingLevelUp = false
        showLevelUpAnimation = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            self.showLevelUpAnimation = false
        }
    }

    // MARK: - Debug

    func resetTodayXPAwards() {
        // Removes today's "already awarded" flags so XP can be re-earned today
        // Does not affect total XP
        let prefix = awardedTodayKey
        let keys = ["calories", "protein", "carbs", "fat", "allMacros", "hydration", "foodLogged", "allTasks"]
        for key in keys {
            UserDefaults.standard.removeObject(forKey: "\(prefix).\(key)")
        }
    }

    // MARK: - Task XP

    func awardTaskCompleted() {
        awardXP(XPManager.xpPerTask)
    }

    func awardAllTasksBonus() {
        guard !hasAwardedToday("allTasks") else { return }
        markAwardedToday("allTasks")
        awardXP(XPManager.xpAllTasksBonus)
    }

    // MARK: - Food logging XP

    func awardFoodLogged() {
        guard !hasAwardedToday("foodLogged") else { return }
        markAwardedToday("foodLogged")
        awardXP(XPManager.xpLoggedFood)
    }

    // MARK: - Macro & hydration goal XP

    func checkAndAwardMacroGoals(nutritionData: NutritionData) {
        var newXP = 0
        var goalsHit = 0
        let totalGoals = 4 // calories, protein, carbs, fat

        if nutritionData.calories >= nutritionData.calorieGoal, !hasAwardedToday("calories") {
            markAwardedToday("calories")
            newXP += XPManager.xpPerMacroGoal
            goalsHit += 1
        }
        if nutritionData.protein >= nutritionData.proteinGoal, !hasAwardedToday("protein") {
            markAwardedToday("protein")
            newXP += XPManager.xpPerMacroGoal
            goalsHit += 1
        }
        if nutritionData.carbohydrates >= nutritionData.carbGoal, !hasAwardedToday("carbs") {
            markAwardedToday("carbs")
            newXP += XPManager.xpPerMacroGoal
            goalsHit += 1
        }
        if nutritionData.fat >= nutritionData.fatGoal, !hasAwardedToday("fat") {
            markAwardedToday("fat")
            newXP += XPManager.xpPerMacroGoal
            goalsHit += 1
        }

        // All macros bonus
        let allMacrosMet = nutritionData.calories >= nutritionData.calorieGoal
            && nutritionData.protein >= nutritionData.proteinGoal
            && nutritionData.carbohydrates >= nutritionData.carbGoal
            && nutritionData.fat >= nutritionData.fatGoal

        if allMacrosMet, !hasAwardedToday("allMacros") {
            markAwardedToday("allMacros")
            newXP += XPManager.xpAllMacrosBonus
        }

        if newXP > 0 { awardXP(newXP) }
    }

    func checkAndAwardHydrationGoal(nutritionData: NutritionData) {
        guard nutritionData.waterOz >= nutritionData.waterGoal else { return }
        guard !hasAwardedToday("hydration") else { return }
        markAwardedToday("hydration")
        awardXP(XPManager.xpPerMacroGoal)
    }
}
