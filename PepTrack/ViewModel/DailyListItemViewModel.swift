//
//  DailyListItemViewModel.swift
//  Dailys
//
//  Created by Lena Frez on 2/18/26.
//

import Combine
import FirebaseAuth
import Foundation
import SwiftUI

class DailyListItemViewModel: ObservableObject {
    @Published var items: [DailyListItem] = []

    private var uid: String { Auth.auth().currentUser?.uid ?? "unknown" }
    private var completeKey:      String { "completedItems.\(uid)" }
    private var dateKey:          String { "lastSavedDate.\(uid)" }
    private var selectedTasksKey: String { "selectedTaskIDs.\(uid)" }
    private let defaults = UserDefaults.standard
    private var authListenerHandle: AuthStateDidChangeListenerHandle?

    var progress: Double {
        guard !items.isEmpty else { return 0 }
        let completed = items.filter(\.isCompleted).count
        return Double(completed) / Double(items.count)
    }

    init() {
        loadDailyTasks()
        authListenerHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            guard let self, user != nil else { return }
            DispatchQueue.main.async { self.loadDailyTasks() }
        }
    }

    deinit {
        if let handle = authListenerHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }

    static func taskPool(for goal: PrimaryGoal?) -> [DailyListItem] {
        switch goal {
        case .loseWeight:
            [
                DailyListItem(id: "lw1", title: "Drink 8 glasses of water"),
                DailyListItem(id: "lw2", title: "Get 30 min of movement"),
                DailyListItem(id: "lw3", title: "Eat a veggie with every meal"),
                DailyListItem(id: "lw4", title: "Log all meals today"),
                DailyListItem(id: "lw5", title: "Skip sugary drinks today"),
                DailyListItem(id: "lw6", title: "Take a 15 min walk after dinner"),
                DailyListItem(id: "lw7", title: "Eat a high protein breakfast"),
                DailyListItem(id: "lw8", title: "Stop eating 2 hrs before bed"),
                DailyListItem(id: "lw9", title: "Choose a fruit instead of dessert"),
                DailyListItem(id: "lw10", title: "Cook at home instead of eating out"),
            ]
        case .gainWeight:
            [
                DailyListItem(id: "gw1", title: "Hit your protein goal today"),
                DailyListItem(id: "gw2", title: "Eat 3 full meals today"),
                DailyListItem(id: "gw3", title: "Drink 8 glasses of water"),
                DailyListItem(id: "gw4", title: "Add a healthy snack between meals"),
                DailyListItem(id: "gw5", title: "Complete a strength workout"),
                DailyListItem(id: "gw6", title: "Eat a post-workout meal or shake"),
                DailyListItem(id: "gw7", title: "Get 7–9 hours of sleep tonight"),
                DailyListItem(id: "gw8", title: "Stretch for 10 min"),
                DailyListItem(id: "gw9", title: "Eat breakfast within 1 hr of waking"),
                DailyListItem(id: "gw10", title: "Log all meals today"),
            ]
        case .maintainWeight:
            [
                DailyListItem(id: "mw1", title: "Drink 8 glasses of water"),
                DailyListItem(id: "mw2", title: "Get 30 min of movement"),
                DailyListItem(id: "mw3", title: "Eat a balanced meal today"),
                DailyListItem(id: "mw4", title: "Log all meals today"),
                DailyListItem(id: "mw5", title: "Get 7–9 hours of sleep tonight"),
                DailyListItem(id: "mw6", title: "Take a 15 min walk"),
                DailyListItem(id: "mw7", title: "Eat slowly and mindfully"),
                DailyListItem(id: "mw8", title: "Skip ultra-processed snacks today"),
                DailyListItem(id: "mw9", title: "Cook at home instead of eating out"),
                DailyListItem(id: "mw10", title: "Hit your calorie goal today"),
            ]
        case nil:
            [
                DailyListItem(id: "d1", title: "Drink 8 glasses of water"),
                DailyListItem(id: "d2", title: "Get 30 min of movement"),
                DailyListItem(id: "d3", title: "Eat a balanced meal today"),
                DailyListItem(id: "d4", title: "Log all meals today"),
                DailyListItem(id: "d5", title: "Get 7–9 hours of sleep tonight"),
            ]
        }
    }

    private func loadDailyTasks() {
        let goal = loadGoal()
        let pool = Self.taskPool(for: goal)
        let count = min(4, pool.count)

        if isNewDay() {
            defaults.set(Date().timeIntervalSince1970, forKey: dateKey)
            defaults.removeObject(forKey: completeKey)

            let selected = pool.shuffled().prefix(count).map(\.id)
            defaults.set(Array(selected), forKey: selectedTasksKey)

            items = pool.filter { selected.contains($0.id) }
        } else {
            let savedIDs = defaults.stringArray(forKey: selectedTasksKey) ?? []

            if savedIDs.isEmpty {
                let selected = pool.shuffled().prefix(count).map(\.id)
                defaults.set(Array(selected), forKey: selectedTasksKey)
                items = pool.filter { selected.contains($0.id) }
            } else {
                items = pool.filter { savedIDs.contains($0.id) }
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
        else { return nil }
        return onboardingData.goal
    }

    func toggle(_ item: DailyListItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        guard !items[index].isCompleted else { return }
        items[index].isCompleted = true
        saveState()
    }

    func reset() {
        defaults.removeObject(forKey: completeKey)
        defaults.removeObject(forKey: dateKey)
        defaults.removeObject(forKey: selectedTasksKey)
        let goal = loadGoal()
        let pool = Self.taskPool(for: goal)
        let count = min(4, pool.count)
        let selected = pool.shuffled().prefix(count).map(\.id)
        defaults.set(Array(selected), forKey: selectedTasksKey)
        defaults.set(Date().timeIntervalSince1970, forKey: dateKey)
        items = pool.filter { selected.contains($0.id) }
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
        let poolIDs = Set(pool.map(\.id))
        let savedSet = Set(savedIDs)
        if !savedIDs.isEmpty, savedSet.isDisjoint(with: poolIDs) {
            reset()
        } else if items.isEmpty {
            loadDailyTasks()
        }
    }

    private func isNewDay() -> Bool {
        let savedTimeInterval = defaults.double(forKey: dateKey)
        guard savedTimeInterval != 0 else { return true }
        let savedDate = Date(timeIntervalSince1970: savedTimeInterval)
        return !Calendar.current.isDateInToday(savedDate)
    }

    private func saveState() {
        guard uid != "unknown" else { return }
        let completedIDs = items.filter(\.isCompleted).map(\.id)
        defaults.set(completedIDs, forKey: completeKey)
        defaults.set(Date().timeIntervalSince1970, forKey: dateKey)
    }
}
