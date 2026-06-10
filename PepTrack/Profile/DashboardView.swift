//
//  DashboardView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import FirebaseAuth
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var xpManager: XPManager

    // External bindings from MainAppView center button
    @Binding var externalShowSearch: Bool
    @Binding var externalShowWater: Bool
    @Binding var externalShowManageCustom: Bool
    @Binding var externalShowTodaysLog: Bool
    @Binding var externalShowProgress: Bool
    @Binding var externalShowHistory: Bool

    init(
        externalShowSearch: Binding<Bool> = .constant(false),
        externalShowWater: Binding<Bool> = .constant(false),
        externalShowManageCustom: Binding<Bool> = .constant(false),
        externalShowTodaysLog: Binding<Bool> = .constant(false),
        externalShowProgress: Binding<Bool> = .constant(false),
        externalShowHistory: Binding<Bool> = .constant(false)
    ) {
        self._externalShowSearch = externalShowSearch
        self._externalShowWater = externalShowWater
        self._externalShowManageCustom = externalShowManageCustom
        self._externalShowTodaysLog = externalShowTodaysLog
        self._externalShowProgress = externalShowProgress
        self._externalShowHistory = externalShowHistory
    }

    enum ActiveSheet: Identifiable {
        case enterMeal
        case changeGoals
        case updateWeight
        var id: Int {
            hashValue
        }
    }

    @State private var activeSheet: ActiveSheet? = nil

    @State private var showBigCelebration: Bool = false
    @State private var pendingBigCelebration: Bool = false

    enum Popup: Equatable {
        case none
        case weightGoal
        case macroSingle(title: String, message: String, button: String)
        case macroAllDone
    }

    @State private var activePopup: Popup = .none
    @State private var showPopup: Bool = false
    @State private var queuedPopup: Popup? = nil

    @State private var lastCalories: Double = 0
    @State private var lastProtein: Double = 0
    @State private var lastCarbs: Double = 0
    @State private var lastFat: Double = 0
    @State private var lastWaterOz: Double = 0

    @State private var pulsingMetricIds: Set<String> = []
    @State private var xpBurstAmount: Int = 0
    @State private var showXPBurst: Bool = false
    @State private var showLevelUpOverlay: Bool = false

    // Required for Patrycks Search functionality
    @State private var selectedFood: Food?
    @State private var selectedFoods: [FoodWithServings] = []
    @State private var showingSearch = false
    @State private var showingManageCustom = false
    @State private var showingProgress = false
    @State private var showingTodaysLog = false
    @State private var showingWaterTracker = false
    @State private var showingHistory = false
    @State private var showingMealSuggestions = false

    private var uid: String? {
        Auth.auth().currentUser?.uid
    }

    private var onboardingDataKey: String {
        "onboardingData.\(uid ?? "unknown")"
    }

    private var isCoveringDashboard: Bool {
        activeSheet != nil
            || showingSearch
            || showingManageCustom
            || showingProgress
            || showingTodaysLog
            || showingWaterTracker
            || showingHistory
            || showingMealSuggestions
            || selectedFood != nil
    }

    private var perUserOnboardingDataJSON: String {
        UserDefaults.standard.string(forKey: onboardingDataKey) ?? ""
    }

    var mainContent: some View {
        dashboardNavigationStack
            .modifier(DashboardLifecycleModifier(
                nutritionData: nutritionData,
                xpManager: xpManager,
                lastCalories: $lastCalories,
                lastProtein: $lastProtein,
                lastCarbs: $lastCarbs,
                lastFat: $lastFat,
                lastWaterOz: $lastWaterOz,
                showingSearch: $showingSearch,
                showingWaterTracker: $showingWaterTracker,
                showingManageCustom: $showingManageCustom,
                showingTodaysLog: $showingTodaysLog,
                showingProgress: $showingProgress,
                showingHistory: $showingHistory,
                externalShowSearch: $externalShowSearch,
                externalShowWater: $externalShowWater,
                externalShowManageCustom: $externalShowManageCustom,
                externalShowTodaysLog: $externalShowTodaysLog,
                externalShowProgress: $externalShowProgress,
                externalShowHistory: $externalShowHistory,
                xpBurstAmount: $xpBurstAmount,
                showXPBurst: $showXPBurst,
                showLevelUpOverlay: $showLevelUpOverlay,
                shows: shows,
                resetCelebrationsIfNeeded: resetCelebrationsIfNeeded,
                presentPopup: presentPopup,
                checkForMissedMacroCelebrations: checkForMissedMacroCelebrations,
                handleMetricCrossing: handleMetricCrossing,
                handleWaterCrossing: handleWaterCrossing
            ))
            .modifier(DashboardSheetsModifier(
                nutritionData: nutritionData,
                activeSheet: $activeSheet,
                showingSearch: $showingSearch,
                selectedFood: $selectedFood,
                selectedFoods: $selectedFoods,
                showingManageCustom: $showingManageCustom,
                showingProgress: $showingProgress,
                showingTodaysLog: $showingTodaysLog,
                showingWaterTracker: $showingWaterTracker,
                showingHistory: $showingHistory,
                showingMealSuggestions: $showingMealSuggestions,
                handleReturnedToDashboardFromSheet: handleReturnedToDashboardFromSheet
            ))
            .modifier(DashboardAlertModifier(
                nutritionData: nutritionData,
                xpManager: xpManager,
                activePopup: activePopup,
                showPopup: $showPopup,
                pendingBigCelebration: $pendingBigCelebration,
                activeSheet: $activeSheet,
                popupTitle: popupTitle,
                popupMessage: popupMessage,
                dismissPopupAndShowNext: dismissPopupAndShowNext,
                startBigCelebrationAnimation: startBigCelebrationAnimation
            ))
    }

    private var dashboardNavigationStack: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerSection
                        nutritionScoreCard
                        todayCard
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
                .background(Color(.systemGroupedBackground))
                .navigationBarTitleDisplayMode(.inline)

                if showBigCelebration {
                    GoalConfettiView()
                        .transition(.opacity)
                        .zIndex(10)
                }

                xpOverlays
            }
        }
    }

    var body: some View {
        mainContent


    }
}

private extension DashboardView {
    private func presentPopup(_ popup: Popup) {
        guard popup != .none else { return }

        if isCoveringDashboard {
            queuedPopup = popup
            return
        }

        if showPopup {
            queuedPopup = popup
            return
        }

        activePopup = popup
        showPopup = true
    }

    func dismissPopupAndShowNext() {
        showPopup = false
        activePopup = .none

        if let next = queuedPopup {
            queuedPopup = nil
            DispatchQueue.main.async {
                presentPopup(next)
            }
        }
    }

    func popupTitle() -> String {
        switch activePopup {
        case .weightGoal:
            "You reached your goal! 🎉"
        case let .macroSingle(title, _, _):
            title
        case .macroAllDone:
            "All targets completed! 🎉"
        case .none:
            ""
        }
    }

    func popupMessage() -> String {
        switch activePopup {
        case .weightGoal:
            "Do you want to change your goal or update your goal weight?"
        case let .macroSingle(_, message, _):
            message
        case .macroAllDone:
            "You crushed your goals today."
        case .none:
            ""
        }
    }
}

private extension DashboardView {
    var onboardingData: OnboardingData? {
        guard !perUserOnboardingDataJSON.isEmpty else { return nil }
        guard let data = perUserOnboardingDataJSON.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(OnboardingData.self, from: data)
    }

    var selectedDashboardMetrics: Set<MetricPreference> {
        let metrics = onboardingData?.metrics ?? []
        if metrics.isEmpty {
            return [.calories, .protein, .carbs, .fat]
        }
        return metrics
    }

    func shows(_ metric: MetricPreference) -> Bool {
        selectedDashboardMetrics.contains(metric)
    }
}

private extension DashboardView {
    var waterCard: some View {
        let iceBlue = Color(red: 0.35, green: 0.72, blue: 1.0)
        let glasses: Double = nutritionData.waterOz
        let goal: Double = nutritionData.waterGoal
        let safeGoal = max(goal, 1.0)
        let rawProgress = Double(glasses) / Double(safeGoal)
        let capped = min(rawProgress, 1.0)
        let met = rawProgress >= 1.0
        let percent = Int((min(rawProgress, 1.0) * 100).rounded())

        // Same eased sigmoid as macroGradientCard so gradient intensifies with progress
        let eased: Double = {
            let p = min(max(capped, 0), 1)
            let k = 7.0
            let x0 = 0.65
            let y = 1.0 / (1.0 + exp(-k * (p - x0)))
            let y0 = 1.0 / (1.0 + exp(-k * (0.0 - x0)))
            let y1 = 1.0 / (1.0 + exp(-k * (1.0 - x0)))
            return (y - y0) / (y1 - y0)
        }()
        let baseOpacity = min(0.13 + 0.30 * eased + (met ? 0.10 : 0.0), 0.55)
        let strokeOpacity = min(0.15 + 0.25 * eased + (met ? 0.10 : 0.0), 0.50)

        let overText: String? = glasses > goal ? "+\(Int(glasses - goal)) oz" : nil

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(iceBlue.opacity(0.95))
                    Text("Hydration")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                Spacer()
                Text("\(percent)%")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                Image(systemName: met ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(met ? .green : .secondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(Int(glasses)) / \(Int(goal)) oz")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                Spacer()
                if let overText {
                    Text(overText)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(Color(.secondaryLabel))
                        .monospacedDigit()
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                        .frame(height: 8)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [iceBlue.opacity(0.95), iceBlue.opacity(0.60)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(capped), height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(
                    LinearGradient(
                        colors: [
                            iceBlue.opacity(baseOpacity * 1.10),
                            iceBlue.opacity(baseOpacity * 0.90),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(iceBlue.opacity(strokeOpacity), lineWidth: met ? 1.5 : 1.0)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .onTapGesture { showingWaterTracker = true }
        .animation(.spring(response: 0.22, dampingFraction: 0.72), value: glasses)
        .animation(.easeInOut(duration: 0.25), value: capped)
    }
}

private extension DashboardView {
    var todayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var celebrationResetKey: String {
        "macroCelebrations.lastReset.\(uid ?? "unknown")"
    }

    func celebratedSetKey(for date: String) -> String {
        "macroCelebrations.celebrated.\(uid ?? "unknown").\(date)"
    }

    func allTargetsCelebratedKey(for date: String) -> String {
        "macroCelebrations.allTargets.\(uid ?? "unknown").\(date)"
    }

    func resetCelebrationsIfNeeded() {
        let defaults = UserDefaults.standard
        let lastReset = defaults.string(forKey: celebrationResetKey) ?? ""
        if lastReset != todayKey {
            defaults.set(todayKey, forKey: celebrationResetKey)
            defaults.set([], forKey: celebratedSetKey(for: todayKey))
            defaults.set(false, forKey: allTargetsCelebratedKey(for: todayKey))
            pendingBigCelebration = false
            pulsingMetricIds.removeAll()
        }
    }

    func loadCelebratedSet() -> Set<String> {
        let defaults = UserDefaults.standard
        let arr = defaults.stringArray(forKey: celebratedSetKey(for: todayKey)) ?? []
        return Set(arr)
    }

    func saveCelebratedSet(_ set: Set<String>) {
        UserDefaults.standard.set(Array(set), forKey: celebratedSetKey(for: todayKey))
    }

    func hasCelebratedAllTargetsToday() -> Bool {
        UserDefaults.standard.bool(forKey: allTargetsCelebratedKey(for: todayKey))
    }

    func setCelebratedAllTargetsToday(_ value: Bool) {
        UserDefaults.standard.set(value, forKey: allTargetsCelebratedKey(for: todayKey))
    }

    func metricId(_ metric: MetricPreference) -> String {
        switch metric {
        case .calories: "calories"
        case .protein: "protein"
        case .carbs: "carbs"
        case .fat: "fat"
        case .hydration: "hydration"
        }
    }

    func goalFor(_ metric: MetricPreference) -> Double {
        switch metric {
        case .calories: nutritionData.calorieGoal
        case .protein: nutritionData.proteinGoal
        case .carbs: nutritionData.carbGoal
        case .fat: nutritionData.fatGoal
        case .hydration: Double(nutritionData.waterGoal)
        }
    }

    func valueFor(_ metric: MetricPreference) -> Double {
        switch metric {
        case .calories: nutritionData.calories
        case .protein: nutritionData.protein
        case .carbs: nutritionData.carbohydrates
        case .fat: nutritionData.fat
        case .hydration: Double(nutritionData.waterOz)
        }
    }

    func isMet(_ metric: MetricPreference) -> Bool {
        let g = max(goalFor(metric), 1)
        return valueFor(metric) >= g
    }

    func shownTargets() -> [MetricPreference] {
        // Exclude hydration from macro celebration tracking
        MetricPreference.allCases.filter { shows($0) && $0 != .hydration }
    }

    func completedCountForShownTargets() -> Int {
        shownTargets().filter { isMet($0) }.count
    }

    func subtitleForProgress(completed: Int, total: Int) -> String {
        guard total > 1 else { return "Keep it up." }

        if completed == 1 {
            return "Keep going to hit all of your targets today."
        }
        if completed == total - 1 {
            return "You’re so close! Only one more target to go."
        }
        return "Keep the momentum going."
    }

    func presentSingleMetricPopup(metric: MetricPreference) {
        let total = shownTargets().count

        if total <= 1 {
            triggerBigCelebrationIfNeeded()
            return
        }

        pulseMetric(metric)

        let metricName = switch metric {
        case .calories: "calorie"
        case .protein: "protein"
        case .carbs: "carb"
        case .fat: "fat"
        case .hydration: "water"
        }

        let completed = completedCountForShownTargets()
        let subtitle = subtitleForProgress(completed: completed, total: total)

        presentPopup(.macroSingle(
            title: "You completed your \(metricName) goal! 🎉",
            message: subtitle,
            button: "Nice!"
        ))
    }

    func startBigCelebrationAnimation() {
        SoundManager.instance.playSound(named: "achievement", withExtension: "wav")
        withAnimation(.easeInOut(duration: 0.2)) {
            showBigCelebration = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.35)) {
                showBigCelebration = false
            }
        }
    }

    func triggerBigCelebrationIfNeeded() {
        guard hasCelebratedAllTargetsToday() == false else { return }

        let total = shownTargets().count
        guard total > 0 else { return }

        let completed = completedCountForShownTargets()
        guard completed == total else { return }

        setCelebratedAllTargetsToday(true)

        pendingBigCelebration = true

        presentPopup(.macroAllDone)
    }

    func checkForMissedMacroCelebrations() {
        // Check missed water celebration
        if shows(.hydration) {
            let waterMet = nutritionData.waterOz >= nutritionData.waterGoal
            var celebrated = loadCelebratedSet()
            if waterMet, !celebrated.contains("hydration") {
                celebrated.insert("hydration")
                saveCelebratedSet(celebrated)
                presentPopup(.macroSingle(
                    title: "You hit your hydration goal! 💧",
                    message: "Great job staying hydrated today.",
                    button: "Nice!"
                ))
            }
        }

        triggerBigCelebrationIfNeeded()

        var celebrated = loadCelebratedSet()

        for metric in shownTargets() {
            let id = metricId(metric)
            if isMet(metric), celebrated.contains(id) == false {
                celebrated.insert(id)
                saveCelebratedSet(celebrated)

                let total = shownTargets().count
                let completed = completedCountForShownTargets()
                if total > 0, completed == total {
                    triggerBigCelebrationIfNeeded()
                } else {
                    presentSingleMetricPopup(metric: metric)
                }
                break
            }
        }
    }

    func handleMetricCrossing(metric: MetricPreference, oldValue: Double, newValue: Double) {
        guard shows(metric) else { return }

        let goal = max(goalFor(metric), 1)
        guard oldValue < goal, newValue >= goal else { return }

        var celebrated = loadCelebratedSet()
        let id = metricId(metric)
        guard celebrated.contains(id) == false else {
            triggerBigCelebrationIfNeeded()
            return
        }

        celebrated.insert(id)
        saveCelebratedSet(celebrated)

        let total = shownTargets().count
        let completed = completedCountForShownTargets()
        if total > 0, completed == total {
            triggerBigCelebrationIfNeeded()
            return
        }

        presentSingleMetricPopup(metric: metric)
    }

    func handleWaterCrossing(oldValue: Double, newValue: Double) {
        let goal = nutritionData.waterGoal
        guard oldValue < goal, newValue >= goal else { return }

        var celebrated = loadCelebratedSet()
        let id = "hydration"
        guard celebrated.contains(id) == false else { return }

        celebrated.insert(id)
        saveCelebratedSet(celebrated)

        pulseMetricId("hydration")

        presentPopup(.macroSingle(
            title: "You hit your hydration goal! 💧",
            message: "Great job staying hydrated today.",
            button: "Nice!"
        ))
    }

    func pulseMetricId(_ id: String) {
        withAnimation(.easeOut(duration: 0.18)) {
            _ = pulsingMetricIds.insert(id)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            withAnimation(.easeOut(duration: 0.18)) {
                _ = pulsingMetricIds.remove(id)
            }
        }
    }

    func pulseMetric(_ metric: MetricPreference) {
        let id = metricId(metric)

        withAnimation(.easeOut(duration: 0.18)) {
            _ = pulsingMetricIds.insert(id)
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            withAnimation(.easeOut(duration: 0.18)) {
                _ = pulsingMetricIds.remove(id)
            }
        }
    }

    func isPulsing(_ metric: MetricPreference) -> Bool {
        pulsingMetricIds.contains(metricId(metric))
    }

    func handleReturnedToDashboardFromSheet() {
        xpManager.triggerPendingLevelUpIfNeeded()
        resetCelebrationsIfNeeded()

        showPopup = false
        activePopup = .none

        DispatchQueue.main.async {
            checkForMissedMacroCelebrations()

            if let next = queuedPopup {
                queuedPopup = nil
                presentPopup(next)
            }
        }
    }
}

private extension DashboardView {
    @ViewBuilder
    var xpOverlays: some View {
        if showXPBurst {
            VStack {
                Spacer()
                Text("+\(xpBurstAmount) XP")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(xpManager.currentLevel.color))
                    .shadow(color: xpManager.currentLevel.color.opacity(0.4), radius: 8, y: 4)
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .opacity
                    ))
                Spacer().frame(height: 120)
            }
            .zIndex(9)
            .allowsHitTesting(false)
        }

        if showLevelUpOverlay {
            LevelUpOverlayView(
                levelNumber: xpManager.levelUpNumber,
                levelName: xpManager.levelUpName,
                levelColor: xpManager.levelUpColor,
                onDismiss: {
                    withAnimation(.easeOut(duration: 0.35)) {
                        showLevelUpOverlay = false
                    }
                }
            )
            .transition(.opacity)
            .zIndex(11)
        }
    }

    var headerSection: some View {
        let name = viewModel.currentUser?.fullname ?? "User"
        let dateString: String = {
            let f = DateFormatter()
            f.dateFormat = "EEEE, MMMM d"
            return f.string(from: Date())
        }()
        let hour = Calendar.current.component(.hour, from: Date())
        let greeting: String = {
            switch hour {
            case 5..<12: return "Good morning,"
            case 12..<17: return "Good afternoon,"
            default: return "Good evening,"
            }
        }()
        return VStack(alignment: .leading, spacing: 8) {
            Text(dateString)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("\(greeting) \(name)")
                .font(.largeTitle)
                .fontWeight(.semibold)

            // XP progress bar
            VStack(spacing: 6) {
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(Color(red: 0.85, green: 0.65, blue: 0.13))
                        Text("Lv.\(xpManager.currentLevel.level)  \(xpManager.currentLevel.name)")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(xpManager.currentLevel.color)
                    }
                    Spacer()
                    Text("\(xpManager.xpIntoCurrentLevel) / \(xpManager.xpNeededForNextLevel) XP")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.tertiarySystemFill))
                            .frame(height: 8)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [xpManager.currentLevel.color, xpManager.currentLevel.color.opacity(0.65)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, geo.size.width * CGFloat(xpManager.progressToNextLevel)), height: 8)
                            .animation(.spring(response: 0.5, dampingFraction: 0.75), value: xpManager.progressToNextLevel)
                    }
                }
                .frame(height: 8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    var todayCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today")
                    .font(.headline)

                Spacer()
            }

            VStack(spacing: 12) {
                if shows(.calories) {
                    macroGradientCard(
                        metric: .calories,
                        title: "Calories",
                        systemImage: "flame.fill",
                        value: nutritionData.calories,
                        goal: nutritionData.calorieGoal,
                        tint: .orange,
                        unit: "kcal"
                    )
                }

                if shows(.protein) {
                    macroGradientCard(
                        metric: .protein,
                        title: "Protein",
                        systemImage: "p.circle.fill",
                        value: nutritionData.protein,
                        goal: nutritionData.proteinGoal,
                        tint: .green,
                        unit: "g"
                    )
                }

                if shows(.carbs) {
                    macroGradientCard(
                        metric: .carbs,
                        title: "Carbs",
                        systemImage: "c.circle.fill",
                        value: nutritionData.carbohydrates,
                        goal: nutritionData.carbGoal,
                        tint: .blue,
                        unit: "g"
                    )
                }

                if shows(.fat) {
                    macroGradientCard(
                        metric: .fat,
                        title: "Fat",
                        systemImage: "f.circle.fill",
                        value: nutritionData.fat,
                        goal: nutritionData.fatGoal,
                        tint: .yellow,
                        unit: "g"
                    )
                }

                if shows(.hydration) {
                    waterCard
                }
            }

            // Suggest a meal button
            Button {
                showingMealSuggestions = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "wand.and.stars")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Suggest a meal")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                .foregroundStyle(Color(red: 0.48, green: 0.18, blue: 0.27))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color(red: 0.96, green: 0.63, blue: 0.72))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            Divider()

            DailyListView()
        }
        .padding()
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

}

private extension DashboardView {
    func macroGradientCard(
        metric: MetricPreference,
        title: String,
        systemImage: String,
        value: Double,
        goal: Double,
        tint: Color,
        unit: String
    ) -> some View {
        let safeGoal = max(goal, 1)
        let rawProgress = max(0, value / safeGoal)
        let capped = min(rawProgress, 1)
        let met = rawProgress >= 1

        let percent = Int((min(max(rawProgress, 0), 1) * 100).rounded())

        let overText: String? = {
            guard value > safeGoal else { return nil }
            let over = value - safeGoal
            return "+\(format0(over)) \(unit)"
        }()

        let eased: Double = {
            let p = min(max(capped, 0), 1)
            let k = 7.0
            let x0 = 0.65
            let y = 1.0 / (1.0 + exp(-k * (p - x0)))
            let y0 = 1.0 / (1.0 + exp(-k * (0.0 - x0)))
            let y1 = 1.0 / (1.0 + exp(-k * (1.0 - x0)))
            return (y - y0) / (y1 - y0)
        }()

        let baseOpacity = min(0.13 + 0.30 * eased + (met ? 0.10 : 0.0), 0.55)
        let strokeOpacity = min(0.15 + 0.25 * eased + (met ? 0.10 : 0.0), 0.50)

        let pulsing = isPulsing(metric)
        let pulseScale: CGFloat = pulsing ? 1.02 : (met ? 1.01 : 1.0)
        let pulseShadow: Double = pulsing ? 0.16 : (met ? 0.12 : 0.0)
        let pulseRadius: CGFloat = pulsing ? 14 : (met ? 10 : 0)
        let pulseY: CGFloat = pulsing ? 8 : (met ? 6 : 0)

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(tint.opacity(0.95))

                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }

                Spacer()

                Text("\(percent)%")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .monospacedDigit()

                Image(systemName: met ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(met ? .green : .secondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(format0(value)) / \(format0(goal)) \(unit)")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .monospacedDigit()

                Spacer()

                if let overText {
                    Text(overText)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(Color(.secondaryLabel))
                        .monospacedDigit()
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                        .frame(height: 8)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    tint.opacity(0.95),
                                    tint.opacity(0.60),
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * CGFloat(capped), height: 8)
                }
            }
            .frame(height: 8)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(
                    LinearGradient(
                        colors: [
                            tint.opacity(baseOpacity * 1.10),
                            tint.opacity(baseOpacity * 0.90),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(tint.opacity(strokeOpacity), lineWidth: met ? 1.5 : 1.0)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: tint.opacity(pulseShadow), radius: pulseRadius, x: 0, y: pulseY)
        .scaleEffect(pulseScale)
        .animation(.spring(response: 0.22, dampingFraction: 0.72), value: pulsing)
        .animation(.easeInOut(duration: 0.25), value: capped)
    }

    func format0(_ v: Double) -> String {
        String(format: "%.0f", v)
    }
}

private extension DashboardView {
    var nutritionScoreCard: some View {
        NutritionScoreCard(
            calories: nutritionData.calories,
            calorieGoal: nutritionData.calorieGoal,
            protein: nutritionData.protein,
            proteinGoal: nutritionData.proteinGoal,
            carbs: nutritionData.carbohydrates,
            carbGoal: nutritionData.carbGoal,
            fat: nutritionData.fat,
            fatGoal: nutritionData.fatGoal,
            waterOz: nutritionData.waterOz,
            waterGoal: nutritionData.waterGoal,
            showsHydration: shows(.hydration)
        )
    }

    var actionButtons: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Actions")
                .font(.headline)
                .foregroundStyle(.primary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                actionTile(
                    icon: "magnifyingglass",
                    label: "Search Foods",
                    tint: Color(red: 0.99, green: 0.41, blue: 0.41)
                ) { showingSearch = true }
                
                actionTile(
                    icon: "fork.knife",
                    label: "My Foods & Meals",
                    tint: Color(red: 0.98, green: 0.55, blue: 0.75)
                ) { showingManageCustom = true }

                actionTile(
                    icon: "drop.fill",
                    label: "Log Water",
                    tint: Color(red: 0.35, green: 0.72, blue: 1.0)
                ) { showingWaterTracker = true }

                actionTile(
                    icon: "list.bullet.rectangle",
                    label: "Today's Log",
                    tint: Color(red: 0.43, green: 0.91, blue: 0.72)
                ) { showingTodaysLog = true }

                actionTile(
                    icon: "chart.bar.fill",
                    label: "Progress",
                    tint: Color(red: 0.99, green: 0.73, blue: 0.45)
                ) { showingProgress = true }

                actionTile(
                    icon: "calendar.badge.clock",
                    label: "History",
                    tint: Color(red: 0.85, green: 0.71, blue: 1.0)
                ) { showingHistory = true }
            }
        }
        .padding()
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.25), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    func actionTile(icon: String, label: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(tint.opacity(0.15))
                        .frame(width: 38, height: 38)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(tint)
                }

                Text(label)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(tint.opacity(0.18), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

}
// MARK: - ViewModifiers to break up type-checking

private struct DashboardLifecycleModifier: ViewModifier {
    @ObservedObject var nutritionData: NutritionData
    @ObservedObject var xpManager: XPManager

    @Binding var lastCalories: Double
    @Binding var lastProtein: Double
    @Binding var lastCarbs: Double
    @Binding var lastFat: Double
    @Binding var lastWaterOz: Double

    @Binding var showingSearch: Bool
    @Binding var showingWaterTracker: Bool
    @Binding var showingManageCustom: Bool
    @Binding var showingTodaysLog: Bool
    @Binding var showingProgress: Bool
    @Binding var showingHistory: Bool

    @Binding var externalShowSearch: Bool
    @Binding var externalShowWater: Bool
    @Binding var externalShowManageCustom: Bool
    @Binding var externalShowTodaysLog: Bool
    @Binding var externalShowProgress: Bool
    @Binding var externalShowHistory: Bool

    @Binding var xpBurstAmount: Int
    @Binding var showXPBurst: Bool
    @Binding var showLevelUpOverlay: Bool

    var shows: (MetricPreference) -> Bool
    var resetCelebrationsIfNeeded: () -> Void
    var presentPopup: (DashboardView.Popup) -> Void
    var checkForMissedMacroCelebrations: () -> Void
    var handleMetricCrossing: (MetricPreference, Double, Double) -> Void
    var handleWaterCrossing: (Double, Double) -> Void

    func body(content: Content) -> some View {
        content
            .task {
                await nutritionData.loadDailyTotalsForCurrentUser()
                await nutritionData.loadHistoryForCurrentUser()
                await MainActor.run { nutritionData.evaluateGoalAchievementPromptFromOnboardingCache() }
                lastCalories = nutritionData.calories
                lastProtein = nutritionData.protein
                lastCarbs = nutritionData.carbohydrates
                lastFat = nutritionData.fat
                lastWaterOz = nutritionData.waterOz
                resetCelebrationsIfNeeded()
                DispatchQueue.main.async {
                    if nutritionData.shouldPromptForNewGoal { presentPopup(.weightGoal) }
                    checkForMissedMacroCelebrations()
                }
            }
            .onAppear {
                xpManager.triggerPendingLevelUpIfNeeded()
                resetCelebrationsIfNeeded()
            }
            .onChange(of: externalShowSearch) { _, v in if v { showingSearch = true; externalShowSearch = false } }
            .onChange(of: externalShowWater) { _, v in if v { showingWaterTracker = true; externalShowWater = false } }
            .onChange(of: externalShowManageCustom) { _, v in if v { showingManageCustom = true; externalShowManageCustom = false } }
            .onChange(of: externalShowTodaysLog) { _, v in if v { showingTodaysLog = true; externalShowTodaysLog = false } }
            .onChange(of: externalShowProgress) { _, v in if v { showingProgress = true; externalShowProgress = false } }
            .onChange(of: externalShowHistory) { _, v in if v { showingHistory = true; externalShowHistory = false } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                resetCelebrationsIfNeeded()
                DispatchQueue.main.async { checkForMissedMacroCelebrations() }
            }
            .onChange(of: nutritionData.shouldPromptForNewGoal) { _, newValue in
                if newValue { DispatchQueue.main.async { presentPopup(.weightGoal) } }
            }
            .onChange(of: nutritionData.calories) { _, newValue in
                resetCelebrationsIfNeeded()
                handleMetricCrossing(.calories, lastCalories, newValue)
                lastCalories = newValue
            }
            .onChange(of: nutritionData.protein) { _, newValue in
                resetCelebrationsIfNeeded()
                handleMetricCrossing(.protein, lastProtein, newValue)
                lastProtein = newValue
            }
            .onChange(of: nutritionData.carbohydrates) { _, newValue in
                resetCelebrationsIfNeeded()
                handleMetricCrossing(.carbs, lastCarbs, newValue)
                lastCarbs = newValue
            }
            .onChange(of: nutritionData.fat) { _, newValue in
                resetCelebrationsIfNeeded()
                handleMetricCrossing(.fat, lastFat, newValue)
                lastFat = newValue
            }
            .onChange(of: nutritionData.waterOz) { _, newValue in
                guard shows(.hydration) else { return }
                resetCelebrationsIfNeeded()
                handleWaterCrossing(lastWaterOz, newValue)
                lastWaterOz = newValue
                xpManager.checkAndAwardHydrationGoal(nutritionData: nutritionData)
            }
            .onChange(of: xpManager.showXPAnimation) { _, show in
                guard show else { return }
                xpBurstAmount = xpManager.lastAwardedXP
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { showXPBurst = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                    withAnimation(.easeOut(duration: 0.3)) { showXPBurst = false }
                }
            }
            .onChange(of: xpManager.showLevelUpAnimation) { _, show in
                withAnimation(.easeIn(duration: 0.25)) { showLevelUpOverlay = show }
            }
    }
}

private struct DashboardSheetsModifier: ViewModifier {
    @ObservedObject var nutritionData: NutritionData

    @Binding var activeSheet: DashboardView.ActiveSheet?
    @Binding var showingSearch: Bool
    @Binding var selectedFood: Food?
    @Binding var selectedFoods: [FoodWithServings]
    @Binding var showingManageCustom: Bool
    @Binding var showingProgress: Bool
    @Binding var showingTodaysLog: Bool
    @Binding var showingWaterTracker: Bool
    @Binding var showingHistory: Bool
    @Binding var showingMealSuggestions: Bool

    var handleReturnedToDashboardFromSheet: () -> Void

    func body(content: Content) -> some View {
        content
            .sheet(item: $activeSheet, onDismiss: { handleReturnedToDashboardFromSheet() }) { sheet in
                switch sheet {
                case .enterMeal: EnterMealDataView().environmentObject(nutritionData)
                case .changeGoals: ChangeGoalsView().environmentObject(nutritionData)
                case .updateWeight: GoalDetailView(startOnUpdateWeight: true).environmentObject(nutritionData)
                }
            }
            .sheet(isPresented: $showingSearch, onDismiss: { handleReturnedToDashboardFromSheet() }) {
                SearchView(nutritionData: nutritionData, selectedFoods: $selectedFoods, isForMeal: false)
            }
            .sheet(item: $selectedFood, onDismiss: { handleReturnedToDashboardFromSheet() }) { food in
                FoodDetailView(food: food, nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingManageCustom, onDismiss: { handleReturnedToDashboardFromSheet() }) {
                ManageCustomView(nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingProgress, onDismiss: { handleReturnedToDashboardFromSheet() }) {
                ProgressLineGraphs(nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingTodaysLog, onDismiss: { handleReturnedToDashboardFromSheet() }) {
                TodaysLogView(nutritionData: nutritionData)
            }
            .sheet(isPresented: $showingWaterTracker, onDismiss: { handleReturnedToDashboardFromSheet() }) {
                WaterTrackerView().environmentObject(nutritionData)
            }
            .sheet(isPresented: $showingHistory, onDismiss: { handleReturnedToDashboardFromSheet() }) {
                HistoryView().environmentObject(nutritionData)
            }
            .sheet(isPresented: $showingMealSuggestions, onDismiss: { handleReturnedToDashboardFromSheet() }) {
                MealSuggestionsView().environmentObject(nutritionData)
            }
    }
}

private struct DashboardAlertModifier: ViewModifier {
    @ObservedObject var nutritionData: NutritionData
    @ObservedObject var xpManager: XPManager

    var activePopup: DashboardView.Popup
    @Binding var showPopup: Bool
    @Binding var pendingBigCelebration: Bool
    @Binding var activeSheet: DashboardView.ActiveSheet?

    var popupTitle: () -> String
    var popupMessage: () -> String
    var dismissPopupAndShowNext: () -> Void
    var startBigCelebrationAnimation: () -> Void

    func body(content: Content) -> some View {
        content
            .alert(popupTitle(), isPresented: $showPopup) {
                alertButtons
            } message: {
                Text(popupMessage())
            }
    }

    @ViewBuilder
    private var alertButtons: some View {
        switch activePopup {
        case .weightGoal:
            Button("Change goals") { nutritionData.acknowledgeGoalAchievementPrompt(); activeSheet = .changeGoals; dismissPopupAndShowNext() }
            Button("Update weights") { nutritionData.acknowledgeGoalAchievementPrompt(); activeSheet = .updateWeight; dismissPopupAndShowNext() }
            Button("Not now", role: .cancel) { nutritionData.acknowledgeGoalAchievementPrompt(); dismissPopupAndShowNext() }
        case let .macroSingle(_, _, button):
            Button(button) {
                dismissPopupAndShowNext()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    xpManager.checkAndAwardMacroGoals(nutritionData: nutritionData)
                    xpManager.checkAndAwardHydrationGoal(nutritionData: nutritionData)
                    xpManager.awardFoodLogged()
                }
            }
        case .macroAllDone:
            Button("Awesome!") {
                if pendingBigCelebration { pendingBigCelebration = false; DispatchQueue.main.async { startBigCelebrationAnimation() } }
                dismissPopupAndShowNext()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    xpManager.checkAndAwardMacroGoals(nutritionData: nutritionData)
                    xpManager.checkAndAwardHydrationGoal(nutritionData: nutritionData)
                    xpManager.awardFoodLogged()
                }
            }
        case .none:
            Button("OK") { dismissPopupAndShowNext() }
        }
    }
}

