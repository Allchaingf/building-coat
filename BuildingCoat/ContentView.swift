//
//  ContentView.swift
//  BuildingCoat
//
//  Main shell: a custom 5-tab bar (Walls • Coats • Beads • Weather • Reports).
//

import SwiftUI

enum MainTab: Int, CaseIterable {
    case walls, coats, beads, weather, reports
    var title: String {
        switch self {
        case .walls: return "Walls"
        case .coats: return "Coats"
        case .beads: return "Beads"
        case .weather: return "Weather"
        case .reports: return "Reports"
        }
    }
    var icon: String {
        switch self {
        case .walls: return "square.grid.2x2"
        case .coats: return "square.stack.3d.up"
        case .beads: return "ruler"
        case .weather: return "cloud.sun"
        case .reports: return "doc.text"
        }
    }
    var iconFill: String { icon + ".fill" }
}

struct MainTabView: View {
    @State private var tab: MainTab = .walls

    var body: some View {
        ZStack(alignment: .bottom) {
            Palette.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .walls:   WallsTab()
                case .coats:   CoatsTab()
                case .beads:   BeadsTab()
                case .weather: WeatherTab()
                case .reports: ReportsTab()
                }
            }
            .padding(.bottom, 6)

            CustomTabBar(tab: $tab)
        }
    }
}

struct CustomTabBar: View {
    @Binding var tab: MainTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.rawValue) { t in
                let on = tab == t
                Button(action: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) { tab = t }
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: on ? t.iconFill : t.icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundColor(on ? Palette.primary : Palette.textMuted)
                            .scaleEffect(on ? 1.12 : 1)
                        Text(t.title)
                            .font(.system(size: 10, weight: on ? .heavy : .semibold))
                            .foregroundColor(on ? Palette.primary : Palette.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.bottom, 22)
        .background(
            Palette.card
                .overlay(Rectangle().fill(Palette.border).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
