//
//  SharedScreenComponents.swift
//  BuildingCoat
//
//  Pieces reused by every tab: wall selector, empty state, save toast, nav styling.
//

import SwiftUI

// MARK: - Toast

struct ToastModifier: ViewModifier {
    @Binding var message: String?
    func body(content: Content) -> some View {
        ZStack {
            content
            if let msg = message {
                VStack {
                    Spacer()
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                        Text(msg).font(.system(size: 14, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Capsule().fill(Palette.ok))
                    .shadow(color: Palette.ok.opacity(0.4), radius: 10, y: 4)
                    .padding(.bottom, 96)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
                        withAnimation(.easeInOut) { message = nil }
                    }
                }
            }
        }
    }
}

extension View {
    func bcToast(_ message: Binding<String?>) -> some View {
        modifier(ToastModifier(message: message))
    }
}

func popToast(_ binding: Binding<String?>, _ text: String) {
    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { binding.wrappedValue = text }
}

// MARK: - Screen header (used inside scrolls)

struct BigHeader: View {
    let title: String
    let subtitle: String
    var icon: String? = nil
    var tint: Color = Palette.primary
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if let icon = icon {
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill(tint.opacity(0.14)).frame(width: 46, height: 46)
                    Image(systemName: icon).font(.system(size: 20, weight: .bold)).foregroundColor(tint)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 22, weight: .heavy)).foregroundColor(Palette.title)
                Text(subtitle).font(.system(size: 13, weight: .semibold)).foregroundColor(Palette.textSecondary)
            }
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Wall selector

struct WallSelectorCard: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        if let wall = store.selectedWall {
            Menu {
                ForEach(store.walls) { w in
                    Button(action: { store.selectedWallID = w.id }) {
                        Label(w.title, systemImage: w.id == wall.id ? "checkmark" : "square")
                    }
                }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(wall.status.color.opacity(0.16)).frame(width: 42, height: 42)
                        Image(systemName: wall.status.icon).foregroundColor(wall.status.color)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Working on").font(.system(size: 11, weight: .bold)).foregroundColor(Palette.textMuted)
                        Text(wall.title).font(.system(size: 16, weight: .heavy)).foregroundColor(Palette.title)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").foregroundColor(Palette.textMuted)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16).fill(Palette.card))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))
            }
        }
    }
}

// MARK: - Empty state

struct EmptyWallsCard: View {
    @EnvironmentObject var store: AppStore
    var message: String = "No walls yet. Add one in the Walls tab, or load a sample to explore."
    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 40, weight: .bold)).foregroundColor(Palette.primaryGlow)
            Text("No facade walls").font(.system(size: 18, weight: .heavy)).foregroundColor(Palette.title)
            Text(message).font(.system(size: 13)).foregroundColor(Palette.textSecondary)
                .multilineTextAlignment(.center)
            Button(action: { store.loadSample() }) {
                Label("Load Sample Wall", systemImage: "sparkles")
            }
            .buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))
        }
        .coatCard(padding: 22)
    }
}

// MARK: - Nav bar styling (called once)

enum BCNav {
    static var configured = false
    static func configure() {
        guard !configured else { return }
        configured = true
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Color(hex: "#F3F8FD"))
        appearance.shadowColor = .clear
        appearance.titleTextAttributes = [.foregroundColor: UIColor(Color(hex: "#102A4A"))]
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor(Color(hex: "#102A4A"))]
        // dynamic for dark
        let dyn = UINavigationBarAppearance()
        dyn.configureWithOpaqueBackground()
        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance
        UINavigationBar.appearance().tintColor = UIColor(Palette.primary)
    }
}

// MARK: - A standard tab container (NavigationView + scroll + bottom inset)

struct TabScaffold<Content: View>: View {
    let navTitle: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    content()
                    Color.clear.frame(height: 92)   // clear the tab bar
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationBarTitle(navTitle, displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear { BCNav.configure() }
    }
}

// MARK: - Detail screen scaffold (for pushed screens)

struct DetailScaffold<Content: View>: View {
    let title: String
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                content()
                Color.clear.frame(height: 40)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
        }
        .background(Palette.bg.ignoresSafeArea())
        .navigationBarTitle(title, displayMode: .inline)
    }
}

// MARK: - Row link used in hubs

struct ToolRow<Destination: View>: View {
    let icon: String
    let title: String
    let subtitle: String
    var tint: Color = Palette.primary
    var hot: Bool = false
    let destination: () -> Destination

    var body: some View {
        NavigationLink(destination: destination()) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 13).fill(tint.opacity(0.14)).frame(width: 44, height: 44)
                    Image(systemName: icon).font(.system(size: 18, weight: .bold)).foregroundColor(tint)
                }
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(Palette.title)
                        if hot {
                            Text("CORE").font(.system(size: 8, weight: .heavy)).foregroundColor(.white)
                                .padding(.horizontal, 5).padding(.vertical, 2)
                                .background(Capsule().fill(Palette.action))
                        }
                    }
                    Text(subtitle).font(.system(size: 12)).foregroundColor(Palette.textSecondary).lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold)).foregroundColor(Palette.textMuted)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Palette.card))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Settings gear toolbar button

struct SettingsGearLink: View {
    var body: some View {
        NavigationLink(destination: SettingsView()) {
            Image(systemName: "gearshape.fill").foregroundColor(Palette.primary)
        }
    }
}
