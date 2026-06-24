//
//  SplashView.swift
//  BuildingCoat
//
//  Thematic splash: a trowel sweeps the facade laying a sand coat, yellow mesh
//  drops in, then the logo springs up. All loops stop cleanly on disappear.
//

import SwiftUI

struct SplashView: View {
    var onFinish: () -> Void

    // animation state flags
    @State private var isVisible = true
    @State private var bgShift = false        // layer 1: background gradient shift
    @State private var trowelSwing = false    // layer 2: trowel loop
    @State private var coatFill: CGFloat = 0   // plaster builds up
    @State private var meshDrop = false       // mesh settles
    @State private var logoIn = false         // layer 3: logo entrance
    @State private var exiting = false

    // single coordinator timer
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    var body: some View {
        ZStack {
            backgroundGradient
            particles
            VStack(spacing: 26) {
                wallSection
                logoSection
            }
            .padding(.horizontal, 40)
        }
        .onAppear(perform: start)
        .onDisappear(perform: stop)
    }

    // Layer 1 — shifting light blue gradient
    private var backgroundGradient: some View {
        LinearGradient(
            colors: [Color(hex: "#F3F8FD"), Color(hex: "#DAE8F6"), Color(hex: "#E7F0FB")],
            startPoint: bgShift ? .topLeading : .bottomTrailing,
            endPoint: bgShift ? .bottomTrailing : .topLeading
        )
        .ignoresSafeArea()
    }

    // soft floating plaster particles
    private var particles: some View {
        ForEach(0..<8, id: \.self) { i in
            particle(i)
        }
    }

    private func particle(_ i: Int) -> some View {
        let diameter: CGFloat = CGFloat(10 + i * 4)
        let xOffset: CGFloat = CGFloat((i % 2 == 0 ? -1 : 1) * (40 + i * 14))
        let yUp: CGFloat = CGFloat(-60 - i * 18)
        let yDown: CGFloat = CGFloat(60 + i * 12)
        let duration: Double = Double(3 + i)
        return Circle()
            .fill(Palette.plaster.opacity(0.16))
            .frame(width: diameter, height: diameter)
            .offset(x: xOffset, y: bgShift ? yUp : yDown)
            .animation(.easeInOut(duration: duration).repeatForever(autoreverses: true), value: bgShift)
    }

    // Layer 2 — wall section being coated by the trowel
    private var wallSection: some View {
        GeometryReader { geo in
            wallStack(width: geo.size.width)
        }
        .frame(height: 150)
        .frame(maxWidth: 240)
        .scaleEffect(exiting ? 1.25 : (logoIn ? 1 : 0.9))
        .opacity(exiting ? 0 : 1)
    }

    private func wallStack(width w: CGFloat) -> some View {
        let coatH: CGFloat = 26 + coatFill * 46
        return ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 18)
                .fill(Palette.card)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.border, lineWidth: 1))

            VStack(spacing: 0) {
                Spacer()
                Rectangle().fill(Palette.plaster.opacity(0.55)).frame(height: 26)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))

            VStack(spacing: 0) {
                Spacer()
                ZStack {
                    Rectangle().fill(Palette.plaster)
                    MeshPattern(spacing: 12)
                        .stroke(Palette.mesh, lineWidth: 2)
                        .opacity(meshDrop ? 0.95 : 0)
                        .offset(y: meshDrop ? 0 : -20)
                }
                .frame(height: coatH)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))

            TrowelView()
                .scaleEffect(0.78)
                .offset(x: trowelSwing ? w * 0.26 : -w * 0.26, y: -coatH - 4)
                .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: trowelSwing)
        }
    }

    // Layer 3 — logo + title
    private var logoSection: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(LinearGradient(colors: [Palette.primary, Palette.primaryActive],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: 78, height: 78)
                    .shadow(color: Palette.primary.opacity(0.4), radius: 16, y: 8)
                Image(systemName: "paintbrush.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundColor(.white)
                    .rotationEffect(.degrees(-30))
            }
            Text("Building Coat")
                .font(.system(size: 28, weight: .heavy))
                .foregroundColor(Palette.title)
            Text("Coat the facade, beat the weather.")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Palette.textSecondary)
        }
        .scaleEffect(exiting ? 1.3 : (logoIn ? 1 : 0.7))
        .opacity(exiting ? 0 : (logoIn ? 1 : 0))
    }

    private func start() {
        isVisible = true
        withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { bgShift = true }
        trowelSwing = true
        // single coordinator timer
        elapsed = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { t in
            elapsed += 0.1
            if elapsed >= 0.5 {
                withAnimation(.easeOut(duration: 1.0)) { coatFill = 1 }
            }
            if elapsed >= 1.3 {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { meshDrop = true }
            }
            if elapsed >= 1.5 {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { logoIn = true }
            }
            if elapsed >= 2.6 {
                t.invalidate()
                withAnimation(.easeIn(duration: 0.45)) { exiting = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    if isVisible { onFinish() }
                }
            }
        }
    }

    private func stop() {
        isVisible = false
        timer?.invalidate(); timer = nil
        bgShift = false; trowelSwing = false; meshDrop = false; logoIn = false
        coatFill = 0
    }
}
