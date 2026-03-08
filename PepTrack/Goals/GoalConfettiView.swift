//
//  GoalConfettiView.swift
//  PepTrack
//
//  Created by lauren liu on 2/28/26.
//  reused lena's confettiview but for goals
//

import SwiftUI

struct ConfettiPiece: Identifiable {
    let id = UUID()
    let color: Color
    let position: CGFloat
    let size: CGFloat
    let rotation: Double
    let speed: Double
}

struct GoalConfettiView: View {
    @State private var pieces: [ConfettiPiece] = []
    @State private var animate = false

    let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple, .pink]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(pieces) { piece in
                    Rectangle()
                        .fill(piece.color)
                        .frame(width: piece.size, height: piece.size * 2.5)
                        .rotationEffect(.degrees(piece.rotation))
                        .position(
                            x: piece.position * geo.size.width,
                            y: animate ? geo.size.height + 50 : -50
                        )
                        .animation(
                            .linear(duration: piece.speed)
                                .repeatForever(autoreverses: false),
                            value: animate
                        )
                }
            }
            .onAppear {
                pieces = (0 ..< 80).map { _ in
                    ConfettiPiece(
                        color: colors.randomElement()!,
                        position: CGFloat.random(in: 0 ... 1),
                        size: CGFloat.random(in: 6 ... 12),
                        rotation: Double.random(in: 0 ... 360),
                        speed: Double.random(in: 2 ... 5)
                    )
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    animate = true
                }
            }
        }
        .background(Color.clear)
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}
