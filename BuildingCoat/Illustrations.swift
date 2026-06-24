//
//  Illustrations.swift
//  BuildingCoat
//
//  Themed vector illustrations: layered wall cross-section, trowel, mesh overlay.
//  Pure SwiftUI Shapes (iOS 14 safe — no Canvas).
//

import SwiftUI

// MARK: - Trowel

struct TrowelView: View {
    var body: some View {
        VStack(spacing: -2) {
            // handle
            RoundedRectangle(cornerRadius: 6)
                .fill(Palette.action)
                .frame(width: 22, height: 30)
                .overlay(
                    VStack(spacing: 3) {
                        ForEach(0..<3) { _ in
                            Circle().fill(Palette.actionActive).frame(width: 4, height: 4)
                        }
                    }
                )
            // tang
            RoundedRectangle(cornerRadius: 2)
                .fill(Color(hex: "#44587A"))
                .frame(width: 10, height: 10)
            // blade
            RoundedRectangle(cornerRadius: 5)
                .fill(
                    LinearGradient(colors: [Color.white, Color(hex: "#CFDEF0")],
                                   startPoint: .top, endPoint: .bottom)
                )
                .frame(width: 86, height: 18)
                .shadow(color: Palette.shadow, radius: 3, y: 2)
        }
    }
}

// MARK: - Diagonal reinforcing mesh overlay

struct MeshPattern: Shape {
    var spacing: CGFloat = 12
    func path(in rect: CGRect) -> Path {
        var p = Path()
        var x = -rect.height
        while x < rect.width + rect.height {
            p.move(to: CGPoint(x: x, y: 0))
            p.addLine(to: CGPoint(x: x + rect.height, y: rect.height))
            p.move(to: CGPoint(x: x + rect.height, y: 0))
            p.addLine(to: CGPoint(x: x, y: rect.height))
            x += spacing
        }
        return p
    }
}

// MARK: - Layered wall cross-section (data driven)

struct LayeredWallView: View {
    var coats: [Coat]
    var meshEnabled: Bool
    var animateProgress: Double = 1   // 0...1, how much of the stack is drawn
    var showTrowel: Bool = false
    var trowelX: CGFloat = 0

    private var sortedCoats: [Coat] { coats.sorted { $0.order < $1.order } }
    private var totalThickness: CGFloat {
        CGFloat(max(1, sortedCoats.reduce(0) { $0 + $1.thicknessMM }))
    }

    var body: some View {
        GeometryReader { geo in
            content(in: geo.size)
        }
    }

    private func content(in size: CGSize) -> some View {
        let substrateH: CGFloat = size.height * 0.32
        let progress: CGFloat = CGFloat(min(1, max(0, animateProgress)))
        let coatsAreaH: CGFloat = (size.height - substrateH) * progress
        return ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 16).fill(Palette.bgSecondary)

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                coatsStack(areaHeight: coatsAreaH)
                substrateBlock(height: substrateH)
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))

            if showTrowel {
                TrowelView()
                    .scaleEffect(0.8)
                    .position(x: size.width * 0.5 + trowelX, y: size.height - substrateH - coatsAreaH - 6)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))
    }

    private func coatsStack(areaHeight: CGFloat) -> some View {
        let total = totalThickness
        return VStack(spacing: 0) {
            ForEach(Array(sortedCoats.enumerated().reversed()), id: \.element.id) { _, coat in
                let frac: CGFloat = CGFloat(coat.thicknessMM) / total
                coatLayer(coat).frame(height: max(6, areaHeight * frac))
            }
        }
    }

    private func coatLayer(_ coat: Coat) -> some View {
        ZStack {
            Rectangle().fill(coat.kind.color)
            if meshEnabled && coat.hasMesh {
                MeshPattern(spacing: 10)
                    .stroke(Palette.mesh, lineWidth: 2)
                    .opacity(0.95)
            }
        }
        .overlay(Rectangle().fill(Color.black.opacity(0.04)).frame(height: 1), alignment: .top)
    }

    private func substrateBlock(height: CGFloat) -> some View {
        ZStack {
            Rectangle().fill(Palette.plaster)
            VStack(spacing: 6) {
                ForEach(0..<3) { r in
                    HStack(spacing: 6) {
                        ForEach(0..<5) { c in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.white.opacity(0.10))
                                .frame(height: 8)
                                .offset(x: r % 2 == 0 ? 0 : 10)
                                .id("\(r)-\(c)")
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
        }
        .frame(height: height)
    }
}

// MARK: - Weather traffic light

struct WeatherTrafficLight: View {
    var verdict: WeatherVerdict
    var body: some View {
        VStack(spacing: 10) {
            light(Palette.weatherStop, on: verdict == .stop)
            light(Palette.warn, on: verdict == .caution)
            light(Palette.ok, on: verdict == .go)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color(hex: "#14315C")))
    }
    private func light(_ color: Color, on: Bool) -> some View {
        Circle()
            .fill(on ? color : color.opacity(0.18))
            .frame(width: 34, height: 34)
            .overlay(Circle().stroke(Color.white.opacity(on ? 0.5 : 0.06), lineWidth: 2))
            .shadow(color: on ? color.opacity(0.7) : .clear, radius: 10)
    }
}

// MARK: - Readiness ring

struct ReadinessRing: View {
    var value: Double   // 0...1
    var size: CGFloat = 64
    var body: some View {
        ZStack {
            Circle().stroke(Palette.border, lineWidth: 7)
            Circle()
                .trim(from: 0, to: CGFloat(max(0.001, value)))
                .stroke(ringColor, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int(value * 100))%")
                .font(.system(size: size * 0.26, weight: .heavy))
                .foregroundColor(Palette.title)
        }
        .frame(width: size, height: size)
    }
    private var ringColor: Color {
        if value >= 0.85 { return Palette.ok }
        if value >= 0.5 { return Palette.primary }
        return Palette.warn
    }
}
