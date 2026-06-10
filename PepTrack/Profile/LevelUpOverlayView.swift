//
//  LevelUpOverlayView.swift
//  PepTrack
//
//  Created by lauren liu on 3/19/26.
//

import Darwin
import SwiftUI

// MARK: - Confetti Particle

private struct ConfettiParticle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var color: Color
    var size: CGFloat
    var rotation: Double
    var velocity: CGSize
    var opacity: Double
    var isRect: Bool
}

// MARK: - LevelUpOverlayView

struct LevelUpOverlayView: View {
    let levelNumber: Int
    let levelName: String
    let levelColor: Color
    let onDismiss: () -> Void

    @State private var cardVisible = false
    @State private var ringPulse = false
    @State private var xpBarProgress: CGFloat = 0
    @State private var particles: [ConfettiParticle] = []
    @State private var particleTimer: Timer? = nil
    @State private var screenSize: CGSize = .zero

    private let confettiColors: [Color] = [
        Color(red: 0.85, green: 0.65, blue: 0.13),
        Color(red: 1.0, green: 0.84, blue: 0.0),
        Color(red: 1.0, green: 0.65, blue: 0.0),
        .white,
        Color(red: 1.0, green: 0.9, blue: 0.4),
    ]

    var body: some View {
        ZStack {
            // Dark backdrop
            Color.black.opacity(0.82)
                .ignoresSafeArea()

            // Confetti layer
            GeometryReader { geo in
                let _ = updateScreenSize(geo.size)
                ForEach(particles) { p in
                    Group {
                        if p.isRect {
                            Rectangle()
                                .fill(p.color)
                                .frame(width: p.size, height: p.size * 0.5)
                                .rotationEffect(.degrees(p.rotation))
                        } else {
                            Circle()
                                .fill(p.color)
                                .frame(width: p.size * 0.7, height: p.size * 0.7)
                        }
                    }
                    .position(x: p.x, y: p.y)
                    .opacity(p.opacity)
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // Main card
            VStack(spacing: 0) {
                // Glowing ring with star
                ZStack {
                    Circle()
                        .stroke(levelColor.opacity(ringPulse ? 0.15 : 0), lineWidth: 20)
                        .frame(width: 120, height: 120)
                        .animation(.easeOut(duration: 0.6).delay(0.5), value: ringPulse)

                    Circle()
                        .stroke(levelColor.opacity(ringPulse ? 0.25 : 0), lineWidth: 10)
                        .frame(width: 100, height: 100)
                        .animation(.easeOut(duration: 0.5).delay(0.55), value: ringPulse)

                    Circle()
                        .fill(Color.white.opacity(0.06))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Circle()
                                .stroke(levelColor, lineWidth: 2.5)
                        )

                    Image(systemName: "star.fill")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color(red: 0.85, green: 0.65, blue: 0.13))
                }
                .padding(.bottom, 20)

                // "LEVEL UP" label
                Text("LEVEL UP")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .kerning(4)
                    .foregroundStyle(levelColor)
                    .padding(.bottom, 8)

                // Level number
                Text("Lv. \(levelNumber)")
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.bottom, 8)

                // Level name pill
                Text(levelName)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(levelColor)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(levelColor.opacity(0.15))
                            .overlay(Capsule().stroke(levelColor.opacity(0.4), lineWidth: 1.5))
                    )
                    .padding(.bottom, 16)

                // Subtitle
                Text("You're on a roll. Keep it up!")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(.bottom, 28)

                // XP progress bar — starts at 0, fills to show fresh start
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 8)
                        Capsule()
                            .fill(levelColor)
                            .frame(width: geo.size.width * xpBarProgress, height: 8)
                            .animation(.easeOut(duration: 1.0).delay(0.6), value: xpBarProgress)
                    }
                }
                .frame(height: 8)
                .padding(.horizontal, 4)
                .padding(.bottom, 32)

                // Continue button
                Button(action: onDismiss) {
                    Text("Continue")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(levelColor)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 40)
            .scaleEffect(cardVisible ? 1.0 : 0.55)
            .opacity(cardVisible ? 1.0 : 0.0)
            .animation(.spring(response: 0.5, dampingFraction: 0.68), value: cardVisible)
        }
        .onAppear {
            // Stagger the entrance
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                cardVisible = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                ringPulse = true
                spawnConfetti()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                xpBarProgress = 0.06 // show tiny sliver — fresh level start
            }
        }
        .onDisappear {
            particleTimer?.invalidate()
        }
    }

    // MARK: - Confetti

    private func updateScreenSize(_ size: CGSize) {
        if screenSize != size {
            DispatchQueue.main.async { screenSize = size }
        }
    }

    private func spawnConfetti() {
        let screenW = screenSize.width
        let screenH = screenSize.height
        let cx = screenW / 2
        let cy = screenH * 0.42

        var newParticles: [ConfettiParticle] = []
        for _ in 0..<80 {
            let angle = Double.random(in: 0..<360) * .pi / 180
            let speed = CGFloat.random(in: 280...600)
            newParticles.append(ConfettiParticle(
                x: cx,
                y: cy,
                color: confettiColors.randomElement()!,
                size: CGFloat.random(in: 5...10),
                rotation: Double.random(in: 0...360),
                velocity: CGSize(
                    width: cos(CGFloat(angle)) * speed * 0.016,
                    height: sin(CGFloat(angle)) * speed * 0.016
                ),
                opacity: 1.0,
                isRect: Bool.random()
            ))
        }
        particles = newParticles

        // Animate particles
        var frame = 0
        particleTimer = Timer.scheduledTimer(withTimeInterval: 1/60, repeats: true) { timer in
            frame += 1
            for i in particles.indices {
                particles[i].x += particles[i].velocity.width
                particles[i].y += particles[i].velocity.height
                particles[i].velocity.height += 0.22 // gravity
                particles[i].velocity.width *= 0.99
                particles[i].rotation += 3.5
                if frame > 30 { particles[i].opacity -= 0.018 }
            }
            if frame > 90 { timer.invalidate(); particles = [] }
        }
    }
}

#Preview {
    LevelUpOverlayView(
        levelNumber: 2,
        levelName: "Getting Started",
        levelColor: .green,
        onDismiss: {}
    )
}
