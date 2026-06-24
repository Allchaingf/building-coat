//
//  BuildingCoatApp.swift
//  BuildingCoat
//
//  App entry + root flow: Splash → Onboarding (first launch) → Main.
//

import SwiftUI

@main
struct BuildingCoatApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var theme = ThemeManager()

    var body: some Scene {
        WindowGroup {
            RootFlowView()
                .environmentObject(store)
                .environmentObject(theme)
                .preferredColorScheme(theme.colorScheme)
        }
    }
}

struct RootFlowView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var showSplash = true

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()

            if showSplash {
                SplashView { withAnimation(.easeInOut(duration: 0.4)) { showSplash = false } }
                    .transition(.opacity)
            } else if !hasCompletedOnboarding {
                OnboardingView {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                        hasCompletedOnboarding = true
                    }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            NotificationManager.shared.requestAuthorization()
        }
    }
}
