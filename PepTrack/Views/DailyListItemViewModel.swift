//
//  DailyListItemViewModel.swift
//  Dailys
//
//  Created by Lena Frez on 2/18/26.
//

import SwiftUI
import Foundation
import Combine
import FirebaseAuth

class DailyListItemViewModel: ObservableObject {
    @Published var items: [DailyListItem] = []
    
    private let defaults = UserDefaults.standard
    private let completeKey = "completedItems"
    private let dateKey = "lastSavedDate"
    private let selectedTasksKey = "selectedTaskIDs"
    private let dailyCountKey = "dailyTaskCount"
    
    var progress: Double {
        guard !items.isEmpty else {return 0}
        let completed = items.filter {$0.isCompleted}.count
        return Double(completed) / Double(items.count)
    }
    
    init() {
        loadDailyTasks()
    }
    
    static func taskPool(for goal: PrimaryGoal?) -> [DailyListItem] {
        switch goal {
        case .loseWeight:
            return [
                DailyListItem(id: "lw1", title: "Drink 8 glasses of water"),
                DailyListItem(id: "lw2", title: "Exercise for 30 min."),
                DailyListItem(id: "lw3", title: "Eat below 500 calories"),
                DailyListItem(id: "lw4", title: "Eat a high protein meal"),
                DailyListItem(id: "lw5", title: "Avoid sugary drinks for a day"),
                DailyListItem(id: "lw6", title: "Take a 20 min walk"),
                DailyListItem(id: "lw7", title: "Eat a vegetable with dinner"),
//                DailyListItem(id: "lw8", title: "Skip late night snacking"),
            ]
        case .gainWeight:
            return [
                DailyListItem(id: "gm1", title: "Hit your protein goal"),
                DailyListItem(id: "gm2", title: "Complete 1 set of workout"),
                DailyListItem(id: "gm3", title: "Drink 8 glasses of water"),
                DailyListItem(id: "gm5", title: "Eat a post-workout meal"),
                DailyListItem(id: "gm6", title: "Stretch for 10 min."),
                DailyListItem(id: "gm8", title: "Eat breakfast today"),
            ]
        case .maintainWeight:
            return [
                DailyListItem(id: "mw1", title: "Drink 8 glasses of water"),
                DailyListItem(id: "mw2", title: "Jog/Walk for 30 min."),
                DailyListItem(id: "mw3", title: "Eat a balanced meal"),
                DailyListItem(id: "mw6", title: "Avoid overeating at dinner"),
                DailyListItem(id: "mw7", title: "Take the stairs today"),
            ]
        case nil:
            return [
                DailyListItem(id: "d1", title: "Drink 8 glasses of water"),
                DailyListItem(id: "d2", title: "Exercise for 30 min."),
                DailyListItem(id: "d3", title: "Jog/Walk for an hr."),
                DailyListItem(id: "d4", title: "Eat a healthy meal"),
            ]
        }
    }
    
    private func loadDailyTasks() {
        let goal = loadGoal()
        let pool = Self.taskPool(for: goal)
        let count = min(4, pool.count) // show 4 tasks per day
        
        if isNewDay() {
            // New day — pick random tasks and save
            defaults.set(Date().timeIntervalSince1970, forKey: dateKey)
            defaults.removeObject(forKey: completeKey)
            
            let selected = pool.shuffled().prefix(count).map {$0.id}
            defaults.set(Array(selected), forKey: selectedTasksKey)
            
            items = pool.filter {selected.contains($0.id)}
        } else {
            // Same day — restore yesterday's selection
            let savedIDs = defaults.stringArray(forKey: selectedTasksKey) ?? []
            
            if savedIDs.isEmpty {
                // Fallback if no saved selection
                let selected = pool.shuffled().prefix(count).map {$0.id}
                defaults.set(Array(selected), forKey: selectedTasksKey)
                items = pool.filter {selected.contains($0.id)}
            } else {
                items = pool.filter {savedIDs.contains($0.id)}
                // Restore completed state
                let completed = Set(defaults.stringArray(forKey: completeKey) ?? [])
                for index in items.indices {
                    items[index].isCompleted = completed.contains(items[index].id)
                }
            }
        }
    }
    
    private func loadGoal() -> PrimaryGoal? {
        let uid = Auth.auth().currentUser?.uid ?? "unknown"
        let key = "onboardingData.\(uid)"
        guard
            let jsonString = defaults.string(forKey: key),
            let data = jsonString.data(using: .utf8),
            let onboardingData = try? JSONDecoder().decode(OnboardingData.self, from: data)
        else {return nil}
        return onboardingData.goal
    }
    
    func toggle(_ item: DailyListItem) {
        guard let index = items.firstIndex(where: {$0.id == item.id}) else {return}
        // Prevent unchecking — once done, it stays done until next day
        guard !items[index].isCompleted else {return}
        items[index].isCompleted = true
        saveState()
    }

    func reset() {
        defaults.removeObject(forKey: completeKey)
        defaults.removeObject(forKey: dateKey)
        defaults.removeObject(forKey: selectedTasksKey)
        let goal = loadGoal()
        let pool = Self.taskPool(for: goal)
        let count = min(4, pool.count) // show 4 tasks per day
        let selected = pool.shuffled().prefix(count).map {$0.id}
        defaults.set(Array(selected), forKey: selectedTasksKey)
        defaults.set(Date().timeIntervalSince1970, forKey: dateKey)
        items = pool.filter {selected.contains($0.id)}
    }

    func resetCompletion() {
        defaults.removeObject(forKey: completeKey)
        for index in items.indices {
            items[index].isCompleted = false
        }
    }

    func reloadIfGoalChanged() {
        let goal = loadGoal()
        let pool = Self.taskPool(for: goal)
        let savedIDs = defaults.stringArray(forKey: selectedTasksKey) ?? []
        let poolIDs = Set(pool.map {$0.id})
        let savedSet = Set(savedIDs)
        if !savedIDs.isEmpty && savedSet.isDisjoint(with: poolIDs) {
            reset()
        } else if items.isEmpty {
            loadDailyTasks()
        }
    }

    private func isNewDay() -> Bool {
        let savedTimeInterval = defaults.double(forKey: dateKey)
        guard savedTimeInterval != 0 else {return true}
        let savedDate = Date(timeIntervalSince1970: savedTimeInterval)
        return !Calendar.current.isDateInToday(savedDate)
    }
    
    private func loadState() {
        if isNewDay() {
            defaults.set(Date().timeIntervalSince1970, forKey: dateKey)
            defaults.removeObject(forKey: completeKey)
        } else {
            let completed = Set(defaults.stringArray(forKey: completeKey) ?? [])
            for index in items.indices {
                items[index].isCompleted = completed.contains(items[index].id)
            }
        }
    }
    
    private func saveState() {
        let completedIDs = items.filter {$0.isCompleted}.map {$0.id}
        defaults.set(completedIDs, forKey: completeKey)
        defaults.set(Date().timeIntervalSince1970, forKey: dateKey)  // ← correct
    }

}
