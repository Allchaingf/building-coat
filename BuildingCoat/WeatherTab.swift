//
//  WeatherTab.swift
//  BuildingCoat
//
//  Weather Window (06) and Reminders Center (18).
//

import SwiftUI

// MARK: - Hub

struct WeatherTab: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    BigHeader(title: "Weather Windows",
                              subtitle: "Render in the right window — beat sun, rain and frost.",
                              icon: "cloud.sun.fill")
                    if store.walls.isEmpty {
                        EmptyWallsCard()
                    } else {
                        WallSelectorCard()
                        if let wall = store.selectedWall {
                            verdictCard(wall)
                            VStack(spacing: 10) {
                                ToolRow(icon: "cloud.sun.fill", title: "Weather Window",
                                        subtitle: "Can you render today?", tint: Palette.primary, hot: true) {
                                    WeatherWindowView(wallID: wall.id)
                                }
                                ToolRow(icon: "bell.badge.fill", title: "Reminders Center",
                                        subtitle: "\(store.reminders.count) local reminders", tint: Palette.action) {
                                    RemindersCenterView()
                                }
                            }
                        }
                    }
                    Color.clear.frame(height: 92)
                }
                .padding(.horizontal, 18).padding(.top, 8)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationBarTitle("Weather", displayMode: .inline)
            .navigationBarItems(trailing: SettingsGearLink())
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear { BCNav.configure() }
    }

    private func verdictCard(_ wall: Wall) -> some View {
        let r = WeatherEngine.evaluate(wall.weather, climate: wall.climate)
        return HStack(spacing: 16) {
            WeatherTrafficLight(verdict: r.verdict)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: r.verdict.icon).foregroundColor(r.verdict.color)
                    Text(r.verdict.rawValue).font(.system(size: 17, weight: .heavy)).foregroundColor(r.verdict.color)
                }
                Text(r.reasons.first ?? "")
                    .font(.system(size: 12)).foregroundColor(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(trimNum(wall.weather.tempC))°C · \(trimNum(wall.weather.humidity))% RH · rain \(trimNum(wall.weather.rainRiskPct))%")
                    .font(.system(size: 11, weight: .semibold)).foregroundColor(Palette.textMuted)
            }
            Spacer(minLength: 0)
        }
        .coatCard()
    }
}

// MARK: - Weather Window (screen 06)

struct WeatherWindowView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                let result = WeatherEngine.evaluate(wall.wrappedValue.weather, climate: wall.wrappedValue.climate)
                DetailScaffold(title: "Weather Window") {
                    BigHeader(title: "Can you render today?",
                              subtitle: "We check your numbers against the climate window.",
                              icon: "cloud.sun.fill")

                    // verdict
                    HStack(spacing: 16) {
                        WeatherTrafficLight(verdict: result.verdict)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Image(systemName: result.verdict.icon).font(.system(size: 18, weight: .bold)).foregroundColor(result.verdict.color)
                                Text(result.verdict.rawValue).font(.system(size: 18, weight: .heavy)).foregroundColor(result.verdict.color)
                            }
                            Text("Climate: \(wall.wrappedValue.climate.rawValue)")
                                .font(.system(size: 12, weight: .semibold)).foregroundColor(Palette.textSecondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .coatCard()

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "slider.horizontal.3", text: "Today's Conditions")
                        ChipPicker(title: "Climate preset", options: ClimatePreset.allCases, label: { $0.rawValue }, selection: wall.climate)
                        sliderRow("Temperature", value: wall.weather.tempC, range: -5...45, unit: "°C", icon: "thermometer", tint: Palette.action)
                        sliderRow("Humidity", value: wall.weather.humidity, range: 0...100, unit: "%", icon: "drop.fill", tint: Palette.primary)
                        sliderRow("Rain risk", value: wall.weather.rainRiskPct, range: 0...100, unit: "%", icon: "cloud.rain.fill", tint: Palette.primary)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Sun / Wind").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                            ChipPicker(title: "", options: SunWind.allCases, label: { $0.rawValue }, selection: wall.weather.sunWind)
                        }
                    }
                    .coatCard()

                    // reasons
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(icon: "list.bullet", text: "Why", tint: result.verdict.color)
                        ForEach(Array(result.reasons.enumerated()), id: \.offset) { _, reason in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.circle.fill").font(.system(size: 12)).foregroundColor(result.verdict.color)
                                Text(reason).font(.system(size: 13)).foregroundColor(Palette.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "Window: \(result.verdict.rawValue)") }) {
                            Label("Check Window", systemImage: "magnifyingglass")
                        }.buttonStyle(PrimaryButtonStyle())
                        Button(action: { popToast($toast, "Window kept") }) {
                            Label("Keep", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: {
                            wall.wrappedValue.weather = WeatherReading(); popToast($toast, "Fields cleared")
                        }) { Label("Clear Fields", systemImage: "xmark.circle") }
                            .buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: LayerSchedulerView(wallID: wallID)) {
                            HStack { Text("Open Layer Scheduler"); Image(systemName: "arrow.right") }
                                .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Palette.primary))
                        }
                    }

                    if result.verdict != .go {
                        Button(action: { addWeatherReminder(wall.wrappedValue) }) {
                            Label("Set a weather-hold reminder", systemImage: "bell.fill")
                        }.buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))
                    }
                }
                .bcToast($toast)
            } else { Text("Wall not found") }
        }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, unit: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: icon).foregroundColor(tint).frame(width: 22)
                Text(title).font(.system(size: 13, weight: .bold)).foregroundColor(Palette.textSecondary)
                Spacer()
                Text("\(trimNum(value.wrappedValue)) \(unit)").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.title)
            }
            Slider(value: value, in: range, step: 1).accentColor(tint)
        }
    }

    private func addWeatherReminder(_ wall: Wall) {
        let r = ReminderItem(type: .weatherPause, wallTitle: wall.title,
                             fireDate: Date().addingTimeInterval(3 * 3600), repeats: false)
        store.addReminder(r)
        popToast($toast, "Weather reminder set")
    }
}

// MARK: - Reminders Center (screen 18)

struct RemindersCenterView: View {
    @EnvironmentObject var store: AppStore
    @State private var type: ReminderType = .nextCoat
    @State private var when = Date().addingTimeInterval(3600)
    @State private var wallTitle = ""
    @State private var repeats = false
    @State private var toast: String?
    @State private var authStatus = "Checking…"

    var body: some View {
        DetailScaffold(title: "Reminders") {
            BigHeader(title: "Local nudges for coats and weather.",
                      subtitle: "Real on-device notifications — no account.",
                      icon: "bell.badge.fill", tint: Palette.action)

            // auth status
            HStack(spacing: 10) {
                Image(systemName: "bell.fill").foregroundColor(Palette.primary)
                Text("Notifications: \(authStatus)").font(.system(size: 13, weight: .semibold)).foregroundColor(Palette.textSecondary)
                Spacer()
                Button("Enable") { NotificationManager.shared.requestAuthorization { _ in refreshAuth() } }
                    .font(.system(size: 13, weight: .bold)).foregroundColor(Palette.primary)
            }
            .coatCard(padding: 12)

            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(icon: "plus.circle.fill", text: "New Reminder", tint: Palette.action)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Reminder Type").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                    ForEach(ReminderType.allCases) { t in
                        let on = type == t
                        HStack {
                            Image(systemName: t.icon).foregroundColor(on ? .white : Palette.primary).frame(width: 22)
                            Text(t.rawValue).font(.system(size: 13, weight: .bold)).foregroundColor(on ? .white : Palette.title)
                            Spacer()
                        }
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 11).fill(on ? Palette.primary : Palette.bgSecondary))
                        .onTapGesture { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { type = t } }
                    }
                }
                DatePicker("When", selection: $when, in: Date()...).font(.system(size: 14, weight: .semibold)).accentColor(Palette.primary)
                wallPicker
                Toggle(isOn: $repeats) {
                    Text("Repeat daily").font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
                }.toggleStyle(SwitchToggleStyle(tint: Palette.primary))
            }
            .coatCard()

            HStack(spacing: 12) {
                Button(action: addReminder) { Label("Add Reminder", systemImage: "bell.badge.fill") }
                    .buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))
                Button(action: { popToast($toast, "Reminders kept") }) {
                    Label("Keep", systemImage: "tray.and.arrow.down.fill")
                }.buttonStyle(SecondaryButtonStyle())
            }
            HStack(spacing: 12) {
                Button(action: { wallTitle = ""; repeats = false; type = .nextCoat; popToast($toast, "Fields cleared") }) {
                    Label("Clear Fields", systemImage: "xmark.circle")
                }.buttonStyle(SecondaryButtonStyle())
                NavigationLink(destination: ReportsExportView()) {
                    HStack { Text("Open Reports"); Image(systemName: "arrow.right") }
                        .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.primary))
                }
            }

            if store.reminders.isEmpty {
                Text("No reminders yet.").font(.system(size: 13)).foregroundColor(Palette.textMuted)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(icon: "list.bullet", text: "Scheduled")
                    ForEach(store.reminders) { r in reminderCard(r) }
                }
            }
        }
        .bcToast($toast)
        .onAppear { refreshAuth(); if wallTitle.isEmpty { wallTitle = store.selectedWall?.title ?? "" } }
    }

    private var wallPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Wall").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
            Menu {
                Button("General (no wall)") { wallTitle = "" }
                ForEach(store.walls) { w in Button(w.title) { wallTitle = w.title } }
            } label: {
                HStack {
                    Text(wallTitle.isEmpty ? "General" : wallTitle).font(.system(size: 15, weight: .semibold)).foregroundColor(Palette.title)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").foregroundColor(Palette.textMuted)
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Palette.bgSecondary))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.border, lineWidth: 1))
            }
        }
    }

    private func reminderCard(_ r: ReminderItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11).fill(Palette.primary.opacity(0.14)).frame(width: 42, height: 42)
                Image(systemName: r.type.icon).foregroundColor(Palette.primary)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(r.type.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.title).lineLimit(1)
                Text("\(r.wallTitle.isEmpty ? "General" : r.wallTitle) · \(dateString(r.fireDate))\(r.repeats ? " · daily" : "")")
                    .font(.system(size: 11)).foregroundColor(Palette.textSecondary)
            }
            Spacer()
            Button(action: { store.removeReminder(r); popToast($toast, "Reminder removed") }) {
                Image(systemName: "trash").foregroundColor(Palette.defect)
            }
        }
        .coatCard(padding: 12)
    }

    private func addReminder() {
        let r = ReminderItem(type: type, wallTitle: wallTitle, fireDate: when, repeats: repeats)
        store.addReminder(r)
        popToast($toast, "Reminder scheduled")
    }
    private func refreshAuth() {
        NotificationManager.shared.authorizationStatus { status in
            switch status {
            case .authorized, .provisional, .ephemeral: authStatus = "On"
            case .denied: authStatus = "Off (Settings)"
            case .notDetermined: authStatus = "Tap Enable"
            @unknown default: authStatus = "Unknown"
            }
        }
    }
    private func dateString(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "d MMM, HH:mm"; return f.string(from: d)
    }
}
