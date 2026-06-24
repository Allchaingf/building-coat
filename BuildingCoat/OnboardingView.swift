//
//  OnboardingView.swift
//  BuildingCoat
//
//  4-screen "coat-builder" onboarding. Each screen has a unique gesture:
//  S1 tap, S2 drag, S3 scroll-driven, S4 long-press. Loops stop on disappear.
//

import SwiftUI

final class OnboardingChoices: ObservableObject {
    @Published var substrate: Substrate = .brickBlock
    @Published var frequency: String = "Per facade"
    @Published var systemType: CoatSystemType = .three
    @Published var units: Units = .metric
    @Published var climate: ClimatePreset = .mild
    @Published var reminderStyle: String = "Gentle"
    @Published var wallTitle: String = ""
    @Published var priority: Priority = .medium
}

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    var onDone: () -> Void

    @StateObject private var choices = OnboardingChoices()
    @State private var page = 0
    private let lastPage = 3

    var body: some View {
        ZStack {
            Palette.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                TabView(selection: $page) {
                    O1SubstrateView().environmentObject(choices).tag(0)
                    O2CoatSystemView().environmentObject(choices).tag(1)
                    O3ClimateView().environmentObject(choices).tag(2)
                    O4FirstWallView(onCreate: finish).environmentObject(choices).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: page)

                bottomBar
            }
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 16) {
            HStack(spacing: 8) {
                ForEach(0...lastPage, id: \.self) { i in
                    Capsule()
                        .fill(i == page ? Palette.primary : Palette.border)
                        .frame(width: i == page ? 26 : 8, height: 8)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                }
            }
            HStack {
                Button("Skip") { finish(mode: .empty) }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Palette.textSecondary)
                Spacer()
                if page < lastPage {
                    Button(action: { withAnimation { page += 1 } }) {
                        HStack(spacing: 6) {
                            Text(nextLabel)
                            Image(systemName: "arrow.right")
                        }
                        .padding(.horizontal, 22)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .frame(width: 180)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 14)
        .padding(.top, 8)
    }

    private var nextLabel: String {
        switch page {
        case 0: return "Set Coats"
        case 1: return "Set Weather"
        case 2: return "First Wall"
        default: return "Next"
        }
    }

    enum StartMode { case now, sample, empty }

    private func finish(mode: StartMode = .now) {
        switch mode {
        case .sample:
            store.loadSample()
        case .empty:
            break
        case .now:
            var w = store.newWall(title: choices.wallTitle.isEmpty ? "Facade Wall 1" : choices.wallTitle,
                                  substrate: choices.substrate,
                                  system: choices.systemType,
                                  climate: choices.climate)
            w.priority = choices.priority
            store.addWall(w)
        }
        UserDefaults.standard.set(choices.units.rawValue, forKey: "bc_units")
        onDone()
    }
    private func finish() { finish(mode: .now) }
}

// MARK: - O1 Substrate (tap to trigger coat burst)

private struct O1SubstrateView: View {
    @EnvironmentObject var choices: OnboardingChoices
    @State private var burst = false
    @State private var ripple = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header("Face Coat Entry", "Turn a facade into a clear render plan.")

                // illustrated scene
                ZStack {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(LinearGradient(colors: [Palette.bgSecondary, Palette.bgDepth],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(height: 190)
                    // wall swatch reacts to substrate
                    ZStack {
                        RoundedRectangle(cornerRadius: 16).fill(Palette.plaster)
                            .frame(width: 150, height: 120)
                        Image(systemName: choices.substrate.icon)
                            .font(.system(size: 46, weight: .bold))
                            .foregroundColor(Color(hex: "#0E2440").opacity(0.5))
                    }
                    .scaleEffect(burst ? 1.06 : 1)
                    // tap burst particles
                    ForEach(0..<10, id: \.self) { i in
                        Circle().fill(Palette.secondary)
                            .frame(width: 8, height: 8)
                            .offset(x: burst ? cos(Double(i) / 10 * .pi * 2) * 90 : 0,
                                    y: burst ? sin(Double(i) / 10 * .pi * 2) * 70 : 0)
                            .opacity(burst ? 0 : 1)
                    }
                    Circle().stroke(Palette.primaryGlow, lineWidth: 3)
                        .frame(width: ripple ? 200 : 60, height: ripple ? 200 : 60)
                        .opacity(ripple ? 0 : 0.7)
                }
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .onTapGesture { triggerBurst() }

                Text("Tap the wall to lay a coat")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Palette.textMuted)
                    .frame(maxWidth: .infinity, alignment: .center)

                VStack(alignment: .leading, spacing: 14) {
                    SectionTitle(icon: "square.grid.3x3.fill", text: "Substrate")
                    HStack(spacing: 10) {
                        ForEach(Substrate.allCases) { s in
                            substrateCard(s)
                        }
                    }
                    ChipPicker(title: "Use Frequency",
                               options: ["Per facade", "Weekly crew", "Occasional"],
                               label: { $0 }, selection: $choices.frequency)
                    ChipPicker(title: "Start Mode",
                               options: ["Guided", "Quick", "Detailed"],
                               label: { $0 }, selection: $choices.reminderStyle)
                }
                .coatCard()
            }
            .padding(20)
        }
    }

    private func substrateCard(_ s: Substrate) -> some View {
        let on = choices.substrate == s
        return VStack(spacing: 8) {
            Image(systemName: s.icon).font(.system(size: 22, weight: .bold))
                .foregroundColor(on ? Palette.action : Palette.textSecondary)
            Text(s.rawValue).font(.system(size: 11, weight: .bold))
                .foregroundColor(on ? Palette.title : Palette.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 14).fill(on ? Palette.action.opacity(0.12) : Palette.bgSecondary))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(on ? Palette.action : Palette.border, lineWidth: on ? 2 : 1))
        .onTapGesture {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { choices.substrate = s }
            triggerBurst()
        }
    }

    private func triggerBurst() {
        burst = false; ripple = false
        withAnimation(.easeOut(duration: 0.5)) { burst = true; ripple = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { burst = false; ripple = false }
    }
}

// MARK: - O2 Coat System (drag to set thickness)

private struct O2CoatSystemView: View {
    @EnvironmentObject var choices: OnboardingChoices
    @State private var coats: [Coat] = AppStore.defaultCoats(for: .three)
    @State private var drag: CGFloat = 0
    @State private var dragCoat: UUID?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header("Coat System", "Build the coat system layer by layer.")

                LayeredWallView(coats: coats, meshEnabled: true)
                    .frame(height: 180)

                Text("Drag a layer row left/right to set its thickness")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Palette.textMuted)
                    .frame(maxWidth: .infinity, alignment: .center)

                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "square.stack.3d.up.fill", text: "System")
                    ChipPicker(title: "", options: CoatSystemType.allCases,
                               label: { $0.rawValue }, selection: Binding(
                                get: { choices.systemType },
                                set: { newVal in
                                    choices.systemType = newVal
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                        coats = AppStore.defaultCoats(for: newVal)
                                    }
                                }))

                    ForEach(coats.indices, id: \.self) { i in
                        coatRow(i)
                    }

                    ChipPicker(title: "Units", options: Units.allCases,
                               label: { $0.rawValue }, selection: $choices.units)
                }
                .coatCard()
            }
            .padding(20)
        }
    }

    private func coatRow(_ i: Int) -> some View {
        let coat = coats[i]
        return HStack(spacing: 12) {
            Circle().fill(coat.kind.color).frame(width: 16, height: 16)
                .overlay(Circle().stroke(Palette.border, lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                Text(coat.kind.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.title)
                Text(coat.hasMesh ? "Mesh embedded" : "No mesh").font(.system(size: 11))
                    .foregroundColor(coat.hasMesh ? Palette.secondary : Palette.textMuted)
            }
            Spacer()
            Text("\(trimNum(coat.thicknessMM)) mm")
                .font(.system(size: 15, weight: .heavy)).foregroundColor(Palette.primary)
                .frame(width: 70, alignment: .trailing)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Palette.bgSecondary))
        .gesture(
            DragGesture()
                .onChanged { v in
                    let delta = v.translation.width / 14
                    var t = coats[i].thicknessMM + delta * 0.15
                    t = min(25, max(1, t))
                    coats[i].thicknessMM = (t * 10).rounded() / 10
                }
        )
    }
}

// MARK: - O3 Climate (scroll-driven traffic light)

private struct ScrollKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

private struct O3ClimateView: View {
    @EnvironmentObject var choices: OnboardingChoices
    @State private var scrollFrac: CGFloat = 0   // 0...1 from scroll
    @State private var crack = false

    private var demoVerdict: WeatherVerdict {
        // scroll downward worsens the simulated weather
        if scrollFrac > 0.66 { return .stop }
        if scrollFrac > 0.33 { return .caution }
        return .go
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header("Climate & Weather Windows", "Set the weather limits for rendering.")
                .padding(.horizontal, 20)

            // scene: traffic light + cracking wall
            HStack(spacing: 16) {
                WeatherTrafficLight(verdict: demoVerdict)
                ZStack {
                    RoundedRectangle(cornerRadius: 14).fill(Palette.plaster).frame(width: 120, height: 120)
                    // crack appears as verdict worsens
                    Path { p in
                        p.move(to: CGPoint(x: 60, y: 8))
                        p.addLine(to: CGPoint(x: 48, y: 50))
                        p.addLine(to: CGPoint(x: 70, y: 72))
                        p.addLine(to: CGPoint(x: 52, y: 112))
                    }
                    .stroke(Palette.weatherStop, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .opacity(demoVerdict == .go ? 0 : (demoVerdict == .caution ? 0.4 : 1))
                    .frame(width: 120, height: 120)
                }
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1).frame(width: 120, height: 120))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)

            Text("Scroll to preview hot / wet conditions")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Palette.textMuted)
                .frame(maxWidth: .infinity, alignment: .center)

            // scroll-driven region
            GeometryReader { outer in
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        GeometryReader { inner -> Color in
                            let minY = inner.frame(in: .named("o3scroll")).minY
                            let frac = min(1, max(0, -minY / 160))
                            DispatchQueue.main.async { scrollFrac = frac }
                            return Color.clear
                        }
                        .frame(height: 0)

                        VStack(alignment: .leading, spacing: 14) {
                            SectionTitle(icon: "thermometer", text: "Thresholds")
                            ChipPicker(title: "Climate", options: ClimatePreset.allCases,
                                       label: { $0.rawValue }, selection: $choices.climate)
                            thresholdRow("Temp Range", "\(trimNum(choices.climate.minTemp))–\(trimNum(choices.climate.maxTemp)) °C", "thermometer")
                            thresholdRow("Humidity", "≤ \(trimNum(choices.climate.maxHumidity)) %", "drop.fill")
                            thresholdRow("Rain Risk", "≤ \(trimNum(choices.climate.maxRainRisk)) %", "cloud.rain.fill")
                            ChipPicker(title: "Reminder Style", options: ["Gentle", "Standard", "Insistent"],
                                       label: { $0 }, selection: $choices.reminderStyle)
                        }
                        .coatCard()
                        Color.clear.frame(height: 120)
                    }
                    .padding(.horizontal, 20)
                }
                .coordinateSpace(name: "o3scroll")
            }
        }
        .padding(.top, 4)
    }

    private func thresholdRow(_ t: String, _ v: String, _ icon: String) -> some View {
        HStack {
            Image(systemName: icon).foregroundColor(Palette.primary).frame(width: 24)
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
            Spacer()
            Text(v).font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.title)
        }
        .padding(.vertical, 8).padding(.horizontal, 12)
        .background(RoundedRectangle(cornerRadius: 11).fill(Palette.bgSecondary))
    }
}

// MARK: - O4 First wall (long-press to create)

private struct O4FirstWallView: View {
    @EnvironmentObject var choices: OnboardingChoices
    var onCreate: (OnboardingView.StartMode) -> Void
    @State private var holdProgress: CGFloat = 0
    @State private var mode: OnboardingView.StartMode = .now

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header("First Wall Record", "Create one wall now or start empty.")

                ZStack {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(LinearGradient(colors: [Palette.primary.opacity(0.14), Palette.bgSecondary],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(height: 150)
                    HStack(spacing: 18) {
                        Image(systemName: "house.fill").font(.system(size: 40)).foregroundColor(Palette.primary)
                        Image(systemName: "square.stack.3d.up.fill").font(.system(size: 34)).foregroundColor(Palette.secondary)
                        Image(systemName: "checkmark.seal.fill").font(.system(size: 34)).foregroundColor(Palette.ok)
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    SectionTitle(icon: "square.and.pencil", text: "Wall")
                    LabeledField(title: "Wall Title", placeholder: "e.g. South Facade", text: $choices.wallTitle)
                    ChipPicker(title: "Priority", options: Priority.allCases,
                               label: { $0.rawValue }, selection: $choices.priority)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Start With").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                        HStack(spacing: 8) {
                            ForEach(starts, id: \.1) { item in
                                let on = item.0 == mode
                                Text(item.1)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(on ? Palette.onAction : Palette.textSecondary)
                                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 11).fill(on ? Palette.secondary : Palette.bgSecondary))
                                    .overlay(RoundedRectangle(cornerRadius: 11).stroke(on ? Palette.secondary : Palette.border, lineWidth: 1))
                                    .onTapGesture {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { mode = item.0 }
                                    }
                            }
                        }
                    }
                }
                .coatCard()

                // long-press to create
                VStack(spacing: 6) {
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 14).fill(Palette.bgSecondary).frame(height: 54)
                        GeometryReader { g in
                            RoundedRectangle(cornerRadius: 14).fill(Palette.action)
                                .frame(width: g.size.width * holdProgress, height: 54)
                        }
                        .frame(height: 54)
                        HStack {
                            Spacer()
                            Text("Hold to Create Wall Record")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(holdProgress > 0.5 ? .white : Palette.onAction)
                            Spacer()
                        }
                    }
                    .onLongPressGesture(minimumDuration: 0.7, maximumDistance: 40, perform: {
                        onCreate(mode)
                    }, onPressingChanged: { pressing in
                        withAnimation(.linear(duration: pressing ? 0.7 : 0.2)) {
                            holdProgress = pressing ? 1 : 0
                        }
                    })
                    Text("Press and hold the bar")
                        .font(.system(size: 11, weight: .semibold)).foregroundColor(Palette.textMuted)
                }

                Button("Just create it") { onCreate(mode) }
                    .buttonStyle(SecondaryButtonStyle())
            }
            .padding(20)
        }
    }

    private var starts: [(OnboardingView.StartMode, String)] {
        [(.now, "Create Now"), (.sample, "Use Sample"), (.empty, "Start Empty")]
    }
}

extension OnboardingView.StartMode: Hashable {}

// helper used by several screens
private func header(_ title: String, _ subtitle: String) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title).font(.system(size: 24, weight: .heavy)).foregroundColor(Palette.title)
        Text(subtitle).font(.system(size: 15, weight: .semibold)).foregroundColor(Palette.textSecondary)
    }
}

