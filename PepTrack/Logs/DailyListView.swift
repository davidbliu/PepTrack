//
//  DailyListView.swift
//  Dailys
//
//  Created by Lena Frez on 2/18/26.
//

import AVKit
import SpriteKit
import SwiftUI

class SoundManager {
    static let instance = SoundManager()
    var player: AVAudioPlayer?

    func playSound(named name: String = "trumpet", withExtension ext: String = "mp3") {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { return }
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.play()
        } catch {
            print("Error playing sound. \(error.localizedDescription)")
        }
    }
}

struct DailyListView: View {
    @EnvironmentObject var xpManager: XPManager
    @StateObject private var vm = DailyListItemViewModel()
    @State var isFullyCompleted = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                VStack(spacing: 8) {
                    HStack {
                        Text("Daily Tasks")
                            .font(.headline)
                            .foregroundColor(.primary)
                        Spacer()
                        Text("\(Int(vm.progress * 100))%")
                            .font(.subheadline.bold())
                    }
                    ProgressView(value: vm.progress)
                        .progressViewStyle(.linear)
                        .tint(progressColor)
                        .animation(.easeInOut, value: vm.progress)
                }

                ForEach(Array(vm.items.enumerated()), id: \.element.id) { index, item in
                    VStack(spacing: 0) {
                        Button {
                            let wasCompleted = item.isCompleted
                            withAnimation(.spring(response: 0.3)) {
                                vm.toggle(item)
                            }
                            // Award XP if task was just completed
                            if !wasCompleted {
                                xpManager.awardTaskCompleted()
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundColor(item.isCompleted ? .green : .secondary)
                                    .animation(.spring(response: 0.3), value: item.isCompleted)
                                Text(item.title)
                                    .font(.subheadline)
                                    .foregroundColor(item.isCompleted ? .secondary : .primary)
                                Spacer()
                            }
                            .padding(.vertical, 12)
                        }
                        .buttonStyle(.plain)
                        if index < vm.items.count - 1 {
                            Divider()
                        }
                    }
                }
            }
            .onAppear {
                if vm.items.isEmpty {
                    vm.reset()
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)) { _ in
                vm.reloadIfGoalChanged()
            }
            .onChange(of: vm.progress) {
                withAnimation {
                    isFullyCompleted = vm.progress >= 1.0
                }
                if vm.progress >= 1.0 {
                    // Award all-tasks bonus
                    xpManager.awardAllTasksBonus()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        withAnimation {
                            isFullyCompleted = false
                        }
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("resetDailyTasks"))) { _ in
                vm.reset()
            }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("resetDailyTasksCompletion"))) { _ in
                vm.resetCompletion()
            }
            if isFullyCompleted {
                GoalConfettiView()
                    .transition(.opacity)
                    .zIndex(1)
                    .onAppear {
                        SoundManager.instance.playSound(named: "trumpet", withExtension: "mp3")
                    }
            }
        }
    }

    private var progressColor: Color {
        switch vm.progress {
        case 0 ..< 0.4: .red
        case 0.4 ..< 0.7: .orange
        case 0.7 ..< 1.0: .yellow
        default: .green
        }
    }
}

#Preview {
    DailyListView()
        .environmentObject(XPManager())
}
