//
//  SettingsView.swift
//  BuildingCoat
//
//  Every control here has a real, persisted effect: theme applies instantly,
//  units/currency feed new estimates, notifications hit UNUserNotificationCenter,
//  backup exports JSON, erase wipes the local store.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var theme: ThemeManager

    @AppStorage("bc_units") private var unitsRaw = Units.metric.rawValue
    @AppStorage("bc_currency") private var currency = "USD"

    @State private var notifStatus = "Checking…"
    @State private var showShare = false
    @State private var shareItems: [Any] = []
    @State private var showEraseAlert = false
    @State private var toast: String?

    private let currencies = ["USD", "EUR", "GBP", "PLN", "UAH"]

    var body: some View {
        DetailScaffold(title: "Settings") {
            BigHeader(title: "Settings", subtitle: "All local. No account, no cloud.", icon: "gearshape.fill")

            // THEME
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(icon: "paintpalette.fill", text: "Appearance")
                HStack(spacing: 8) {
                    ForEach(ThemeMode.allCases) { mode in
                        themeChip(mode)
                    }
                }
                Text("Switches the whole app immediately and is remembered next launch.")
                    .font(.system(size: 11)).foregroundColor(Palette.textMuted)
            }
            .coatCard()

            // UNITS + CURRENCY
            VStack(alignment: .leading, spacing: 14) {
                SectionTitle(icon: "ruler.fill", text: "Units & Currency")
                ChipPicker(title: "Units", options: Units.allCases, label: { $0.rawValue },
                           selection: Binding(
                            get: { Units(rawValue: unitsRaw) ?? .metric },
                            set: { unitsRaw = $0.rawValue }))
                Text("Areas show in \(currentArea). Length in \(currentLength).")
                    .font(.system(size: 11)).foregroundColor(Palette.textMuted)
                ChipPicker(title: "Default currency", options: currencies, label: { $0 }, selection: $currency)
                Text("Applied to new wall estimates.").font(.system(size: 11)).foregroundColor(Palette.textMuted)
            }
            .coatCard()

            // NOTIFICATIONS
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(icon: "bell.fill", text: "Notifications")
                HStack {
                    Text("Permission").font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
                    Spacer()
                    Text(notifStatus).font(.system(size: 13, weight: .bold)).foregroundColor(Palette.primary)
                }
                Button(action: { NotificationManager.shared.requestAuthorization { _ in refreshNotif() } }) {
                    Label("Enable Notifications", systemImage: "bell.badge.fill")
                }.buttonStyle(PrimaryButtonStyle())
                if !store.reminders.isEmpty {
                    Button(action: cancelAllReminders) {
                        Label("Cancel all \(store.reminders.count) reminders", systemImage: "bell.slash.fill")
                    }.buttonStyle(SecondaryButtonStyle())
                }
            }
            .coatCard()

            // DATA
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(icon: "externaldrive.fill", text: "Data & Backup")
                HStack(spacing: 10) {
                    StatPill(icon: "square.grid.2x2.fill", value: "\(store.walls.count)", caption: "Walls")
                    StatPill(icon: "bell.fill", value: "\(store.reminders.count)", caption: "Reminders", tint: Palette.action)
                    StatPill(icon: "exclamationmark.triangle.fill",
                             value: "\(store.walls.reduce(0) { $0 + $1.defects.count })", caption: "Defects", tint: Palette.defect)
                }
                Button(action: exportData) { Label("Export Data (JSON)", systemImage: "square.and.arrow.up") }
                    .buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))
                Button(action: { store.loadSample(); popToast($toast, "Sample wall added") }) {
                    Label("Add Sample Wall", systemImage: "sparkles")
                }.buttonStyle(SecondaryButtonStyle())
                Button(action: { showEraseAlert = true }) { Label("Erase All Data", systemImage: "trash.fill") }
                    .buttonStyle(PrimaryButtonStyle(fill: Palette.defect, fg: .white))
            }
            .coatCard()

            // ABOUT
            VStack(alignment: .leading, spacing: 8) {
                SectionTitle(icon: "info.circle.fill", text: "About")
                aboutRow("App", "Building Coat")
                aboutRow("Version", appVersion)
                aboutRow("Storage", "On-device (UserDefaults / JSON)")
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "hand.raised.fill").foregroundColor(Palette.ok).font(.system(size: 12))
                    Text("Your walls, photos, systems, costs and PDFs stay on this device. Nothing is uploaded; export only when you choose to share.")
                        .font(.system(size: 12)).foregroundColor(Palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 4)
            }
            .coatCard()
        }
        .bcToast($toast)
        .onAppear { refreshNotif() }
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        .alert(isPresented: $showEraseAlert) {
            Alert(title: Text("Erase all data?"),
                  message: Text("This permanently removes every wall, reminder and signoff from this device."),
                  primaryButton: .destructive(Text("Erase")) {
                      store.eraseAll(); popToast($toast, "All data erased")
                  },
                  secondaryButton: .cancel())
        }
    }

    // MARK: pieces

    private func themeChip(_ mode: ThemeMode) -> some View {
        let on = theme.mode == mode
        return VStack(spacing: 6) {
            Image(systemName: mode.icon).font(.system(size: 18, weight: .bold))
                .foregroundColor(on ? .white : Palette.primary)
            Text(mode.label).font(.system(size: 12, weight: .bold))
                .foregroundColor(on ? .white : Palette.textSecondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 14).fill(on ? Palette.primary : Palette.bgSecondary))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(on ? Palette.primary : Palette.border, lineWidth: 1))
        .onTapGesture {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { theme.mode = mode }
        }
    }

    private func aboutRow(_ t: String, _ v: String) -> some View {
        HStack {
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textSecondary)
            Spacer()
            Text(v).font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.title)
        }
    }

    private var currentArea: String { (Units(rawValue: unitsRaw) ?? .metric).area }
    private var currentLength: String { (Units(rawValue: unitsRaw) ?? .metric).length }
    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return v
    }

    // MARK: actions

    private func refreshNotif() {
        NotificationManager.shared.authorizationStatus { status in
            switch status {
            case .authorized, .provisional, .ephemeral: notifStatus = "On"
            case .denied: notifStatus = "Off"
            case .notDetermined: notifStatus = "Not set"
            @unknown default: notifStatus = "Unknown"
            }
        }
    }
    private func cancelAllReminders() {
        store.reminders.forEach { NotificationManager.shared.cancel(id: $0.notificationID) }
        store.reminders.removeAll()
        popToast($toast, "Reminders cancelled")
    }
    private func exportData() {
        if let url = BackupWriter.exportWalls(store.walls) {
            shareItems = [url]; showShare = true
        } else { popToast($toast, "Nothing to export") }
    }
}
