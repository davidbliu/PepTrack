//
//  DashboardView.swift
//  PepTrack
//
//  Created by lauren liu on 2/4/26.
//

import SwiftUI
import FirebaseAuth

struct DashboardView: View {
    @EnvironmentObject var nutritionData: NutritionData
    @EnvironmentObject var viewModel: AuthViewModel

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("onboardingData") private var onboardingDataJSON: String = ""

    private enum ActiveSheet: Identifiable {
        case enterMeal
        case changeGoals
        case updateWeight
        var id: Int { hashValue }
    }

    @State private var activeSheet: ActiveSheet? = nil

    @State private var showBigCelebration: Bool = false
    @State private var pendingBigCelebration: Bool = false

    private enum Popup: Equatable {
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

    @State private var pulsingMetricIds: Set<String> = []

    // Required for Patrycks Search functionality
    @State private var selectedFood: Food?
    @State private var selectedFoods: [FoodWithServings] = []
    @State private var showingSearch = false
    @State private var showingManageCustom = false
    @State private var showingProgress = false
    @State private var showingTodaysLog = false

    private var uid: String? { Auth.auth().currentUser?.uid }

    private var onboardingDataKey: String {
        "onboardingData.\(uid ?? "unknown")"
    }
    
    private var isCoveringDashboard: Bool {
        activeSheet != nil
        || showingSearch
        || showingManageCustom
        || showingProgress
        || showingTodaysLog
        || selectedFood != nil
    }

    private var perUserOnboardingDataJSON: String {
        UserDefaults.standard.string(forKey: onboardingDataKey) ?? ""
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerSection
                        todayCard
                        goalsSection
                            .padding(.top, 6)
                        actionButtons  // Patryck's buttons
                            .padding(.top, 6)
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
            }
        }
        .task {
            await nutritionData.loadDailyTotalsForCurrentUser()
            await nutritionData.loadHistoryForCurrentUser()

            await MainActor.run {
                nutritionData.evaluateGoalAchievementPromptFromOnboardingCache()
            }

            lastCalories = nutritionData.calories
            lastProtein = nutritionData.protein
            lastCarbs = nutritionData.carbohydrates
            lastFat = nutritionData.fat

            resetCelebrationsIfNeeded()

            DispatchQueue.main.async {
                if nutritionData.shouldPromptForNewGoal {
                    presentPopup(.weightGoal)
                }
                checkForMissedMacroCelebrations()
            }
        }
        .onAppear {
            resetCelebrationsIfNeeded()

            DispatchQueue.main.async {
                if nutritionData.shouldPromptForNewGoal {
                    presentPopup(.weightGoal)
                }
                checkForMissedMacroCelebrations()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            resetCelebrationsIfNeeded()
            DispatchQueue.main.async {
                checkForMissedMacroCelebrations()
            }
        }
        .onChange(of: nutritionData.shouldPromptForNewGoal) { _, newValue in
            if newValue {
                DispatchQueue.main.async {
                    presentPopup(.weightGoal)
                }
            }
        }

        .onChange(of: nutritionData.calories) { _, newValue in
            resetCelebrationsIfNeeded()
            handleMetricCrossing(metric: .calories, oldValue: lastCalories, newValue: newValue)
            lastCalories = newValue
        }
        .onChange(of: nutritionData.protein) { _, newValue in
            resetCelebrationsIfNeeded()
            handleMetricCrossing(metric: .protein, oldValue: lastProtein, newValue: newValue)
            lastProtein = newValue
        }
        .onChange(of: nutritionData.carbohydrates) { _, newValue in
            resetCelebrationsIfNeeded()
            handleMetricCrossing(metric: .carbs, oldValue: lastCarbs, newValue: newValue)
            lastCarbs = newValue
        }
        .onChange(of: nutritionData.fat) { _, newValue in
            resetCelebrationsIfNeeded()
            handleMetricCrossing(metric: .fat, oldValue: lastFat, newValue: newValue)
            lastFat = newValue
        }

        .sheet(item: $activeSheet, onDismiss: {
            handleReturnedToDashboardFromSheet()
        }) { sheet in
            switch sheet {
            case .enterMeal:
                EnterMealDataView()
                    .environmentObject(nutritionData)

            case .changeGoals:
                ChangeGoalsView()
                    .environmentObject(nutritionData)

            case .updateWeight:
                GoalDetailView(startOnUpdateWeight: true)
                    .environmentObject(nutritionData)
            }
        }
        .sheet(isPresented: $showingSearch, onDismiss: {
            handleReturnedToDashboardFromSheet()
        }) {
            SearchView(nutritionData: nutritionData, selectedFoods: $selectedFoods, isForMeal: false)
        }
        .sheet(item: $selectedFood, onDismiss: {
            handleReturnedToDashboardFromSheet()
        }) { food in
            FoodDetailView(food: food, nutritionData: nutritionData)
        }
        .sheet(isPresented: $showingManageCustom, onDismiss: {
            handleReturnedToDashboardFromSheet()
        }) {
            ManageCustomView(nutritionData: nutritionData)
        }
        .sheet(isPresented: $showingProgress, onDismiss: {
            handleReturnedToDashboardFromSheet()
        }) {
            ProgressLineGraphs(nutritionData: nutritionData)
        }
        .sheet(isPresented: $showingTodaysLog, onDismiss: {
            handleReturnedToDashboardFromSheet()
        }) {
            TodaysLogView(nutritionData: nutritionData)
        }

        .alert(popupTitle(), isPresented: $showPopup) {
            switch activePopup {
            case .weightGoal:
                Button("Change goals") {
                    nutritionData.acknowledgeGoalAchievementPrompt()
                    activeSheet = .changeGoals
                    dismissPopupAndShowNext()
                }

                Button("Update weights") {
                    nutritionData.acknowledgeGoalAchievementPrompt()
                    activeSheet = .updateWeight
                    dismissPopupAndShowNext()
                }

                Button("Not now", role: .cancel) {
                    nutritionData.acknowledgeGoalAchievementPrompt()
                    dismissPopupAndShowNext()
                }

            case .macroSingle(_, _, let button):
                Button(button) {
                    dismissPopupAndShowNext()
                }

            case .macroAllDone:
                Button("Awesome!") {
                    if pendingBigCelebration {
                        pendingBigCelebration = false
                        DispatchQueue.main.async {
                            startBigCelebrationAnimation()
                        }
                    }
                    dismissPopupAndShowNext()
                }

            case .none:
                Button("OK") {
                    dismissPopupAndShowNext()
                }
            }
        } message: {
            Text(popupMessage())
        }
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
            return "You reached your goal! 🎉"
        case .macroSingle(let title, _, _):
            return title
        case .macroAllDone:
            return "All targets completed! 🎉"
        case .none:
            return ""
        }
    }

    func popupMessage() -> String {
        switch activePopup {
        case .weightGoal:
            return "Do you want to change your goal or update your goal weight?"
        case .macroSingle(_, let message, _):
            return message
        case .macroAllDone:
            return "You crushed your goals today."
        case .none:
            return ""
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
        case .calories: return "calories"
        case .protein: return "protein"
        case .carbs: return "carbs"
        case .fat: return "fat"
        }
    }

    func goalFor(_ metric: MetricPreference) -> Double {
        switch metric {
        case .calories: return nutritionData.calorieGoal
        case .protein: return nutritionData.proteinGoal
        case .carbs: return nutritionData.carbGoal
        case .fat: return nutritionData.fatGoal
        }
    }

    func valueFor(_ metric: MetricPreference) -> Double {
        switch metric {
        case .calories: return nutritionData.calories
        case .protein: return nutritionData.protein
        case .carbs: return nutritionData.carbohydrates
        case .fat: return nutritionData.fat
        }
    }

    func isMet(_ metric: MetricPreference) -> Bool {
        let g = max(goalFor(metric), 1)
        return valueFor(metric) >= g
    }

    func shownTargets() -> [MetricPreference] {
        MetricPreference.allCases.filter { shows($0) }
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

        let metricName: String = {
            switch metric {
            case .calories: return "calorie"
            case .protein: return "protein"
            case .carbs: return "carb"
            case .fat: return "fat"
            }
        }()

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
    var headerSection: some View {
        let name = viewModel.currentUser?.fullname ?? "User"
        let dateString: String = {
            let f = DateFormatter()
            f.dateFormat = "EEEE, MMMM d"
            return f.string(from: Date())
        }()
        return VStack(alignment: .leading, spacing: 8) {
            Text(dateString)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("Welcome, \(name)")
                .font(.largeTitle)
                .fontWeight(.semibold)

            HStack(spacing: 6) {
                if nutritionData.currentLoggingStreak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil.circle.fill")
                            .font(.caption2)
                        Text("\(nutritionData.currentLoggingStreak) Day Logging Streak")
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.blue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.blue.opacity(0.1))
                    .clipShape(Capsule())
                }

                if nutritionData.allMacrosStreak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.caption2)
                        Text("\(nutritionData.allMacrosStreak) Day Nutrition Streak")
                            .font(.caption2)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(Capsule())
                }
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
            }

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

    var goalsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            NavigationLink {
                GoalDetailView()
                    .environmentObject(nutritionData)
            } label: {
                GoalOverviewCard(
                    nutritionData: nutritionData,
                    onboardingData: onboardingData
                )
            }
            .buttonStyle(.plain)
        }
    }

    var dailyTasksSection: some View {
        DailyListView()
            .frame(height: 280)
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

        let baseOpacity = min(0.10 + 0.26 * eased + (met ? 0.10 : 0.0), 0.50)
        let strokeOpacity = min(0.12 + 0.22 * eased + (met ? 0.10 : 0.0), 0.45)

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
                                    tint.opacity(0.60)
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
                            tint.opacity(baseOpacity * 0.90)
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
    var actionButtons: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Actions")
                .font(.headline)
                .foregroundStyle(.primary)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                actionTile(
                    icon: "magnifyingglass",
                    label: "Search Foods",
                    tint: Color.blue
                ) { showingSearch = true }

                actionTile(
                    icon: "fork.knife",
                    label: "My Foods & Meals",
                    tint: Color.purple
                ) { showingManageCustom = true }

                actionTile(
                    icon: "chart.bar.fill",
                    label: "Progress",
                    tint: Color.orange
                ) { showingProgress = true }

                actionTile(
                    icon: "list.bullet.rectangle",
                    label: "Today's Log",
                    tint: Color.teal
                ) { showingTodaysLog = true }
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
