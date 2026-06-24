//
//  Theme.swift
//  BuildingCoat
//
//  Design system: palette, theme manager, reusable components.
//  Everything here is iOS 14 compatible.
//

import SwiftUI

// MARK: - Color from hex

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        let r, g, b, a: UInt64
        switch s.count {
        case 8: (r, g, b, a) = ((v >> 24) & 0xff, (v >> 16) & 0xff, (v >> 8) & 0xff, v & 0xff)
        default: (r, g, b, a) = ((v >> 16) & 0xff, (v >> 8) & 0xff, v & 0xff, 255)
        }
        self.init(.sRGB,
                  red: Double(r) / 255, green: Double(g) / 255,
                  blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

/// A color that adapts to light/dark automatically (and respects a forced scheme).
private func dyn(_ light: String, _ dark: String) -> Color {
    Color(UIColor { trait in
        UIColor(Color(hex: trait.userInterfaceStyle == .dark ? dark : light))
    })
}

// MARK: - Palette (exact spec hex codes)

enum Palette {
    // Backgrounds (light spec / sensible dark)
    static let bg          = dyn("#F3F8FD", "#0E1726")
    static let bgSecondary = dyn("#E7F0FB", "#15213A")
    static let bgDepth     = dyn("#DAE8F6", "#08101C")

    // Cards
    static let card        = dyn("#FFFFFF", "#182740")
    static let cardHover   = dyn("#F4F9FE", "#213354")
    static let border      = dyn("#C9DCEF", "#2C3F66")
    static let divider     = dyn("#E2ECF7", "#22324F")

    // Brand (constant across schemes)
    static let primary     = Color(hex: "#1F6FE0")
    static let primaryActive = Color(hex: "#1557BC")
    static let primaryGlow = Color(hex: "#5C9BF0")

    static let action      = Color(hex: "#F77A1E")   // main orange button
    static let actionActive = Color(hex: "#E0650C")
    static let actionGlow  = Color(hex: "#FF9A4D")

    static let secondary   = Color(hex: "#F6BE24")   // yellow
    static let secondaryGlow = Color(hex: "#FFD862")

    // Material / drawing
    static let plaster     = Color(hex: "#D8B27A")   // sand
    static let plasterLight = Color(hex: "#EAD2A6")
    static let layer       = Color(hex: "#1F6FE0")
    static let mesh        = Color(hex: "#F6BE24")
    static let weatherStop = Color(hex: "#F77A1E")

    // Status
    static let ok      = Color(hex: "#2FA85A")
    static let working = Color(hex: "#1F6FE0")
    static let warn    = Color(hex: "#F6BE24")
    static let defect  = Color(hex: "#EF4444")

    // Text
    static let title      = dyn("#102A4A", "#EAF1FF")
    static let textPrimary = dyn("#14315C", "#DCE7FF")
    static let textSecondary = dyn("#44587A", "#A9BCDC")
    static let textMuted  = dyn("#8AA0BE", "#647499")

    // Button text
    static let onPrimary = Color.white
    static let onAction  = Color(hex: "#0E2440")
    static let onSecondary = Color(hex: "#1A2E12")

    static let shadow = Color(hex: "#14315C").opacity(0.10)
}

// MARK: - Theme manager (light / dark / system)

enum ThemeMode: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.fill"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }
}

final class ThemeManager: ObservableObject {
    @AppStorage("themeMode") var rawMode: String = ThemeMode.system.rawValue {
        willSet { objectWillChange.send() }
    }
    var mode: ThemeMode {
        get { ThemeMode(rawValue: rawMode) ?? .system }
        set { rawMode = newValue.rawValue }
    }
    var colorScheme: ColorScheme? {
        switch mode {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

// MARK: - Reusable components

/// Soft brand card container.
struct CoatCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Palette.border, lineWidth: 1)
            )
            .shadow(color: Palette.shadow, radius: 10, x: 0, y: 6)
    }
}

extension View {
    func coatCard(padding: CGFloat = 16) -> some View {
        CoatCard(padding: padding) { self }
    }
}

/// Press-scale button styles.
struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Palette.primary
    var fg: Color = .white
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(fg)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous).fill(fill)
            )
            .shadow(color: fill.opacity(0.35), radius: configuration.isPressed ? 4 : 12, x: 0, y: 6)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(Palette.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Palette.bgSecondary)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Palette.border, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Big action (orange) button — the spec's main CTA.
func actionButtonStyle() -> PrimaryButtonStyle {
    PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction)
}

/// Section heading with icon.
struct SectionTitle: View {
    let icon: String
    let text: String
    var tint: Color = Palette.primary
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(tint)
            Text(text)
                .font(.system(size: 13, weight: .heavy))
                .foregroundColor(Palette.textSecondary)
                .textCase(.uppercase)
            Spacer(minLength: 0)
        }
    }
}

/// Labeled input field (text).
struct LabeledField: View {
    let title: String
    var placeholder: String = ""
    @Binding var text: String
    var keyboard: UIKeyboardType = .default
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Palette.textSecondary)
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Palette.title)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Palette.bgSecondary))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.border, lineWidth: 1))
        }
    }
}

/// Numeric field bound to a Double via formatted text.
struct NumberField: View {
    let title: String
    @Binding var value: Double
    var suffix: String = ""
    @State private var text: String = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Palette.textSecondary)
            HStack(spacing: 6) {
                TextField("0", text: $text)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(Palette.title)
                    .onChange(of: text) { newValue in
                        let cleaned = newValue.replacingOccurrences(of: ",", with: ".")
                        value = Double(cleaned) ?? 0
                    }
                if !suffix.isEmpty {
                    Text(suffix)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Palette.textMuted)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Palette.bgSecondary))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.border, lineWidth: 1))
        }
        .onAppear { text = value == 0 ? "" : trimNum(value) }
    }
}

/// Selectable chip row.
struct ChipPicker<T: Hashable>: View {
    let title: String
    let options: [T]
    let label: (T) -> String
    @Binding var selection: T
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !title.isEmpty {
                Text(title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Palette.textSecondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(options, id: \.self) { opt in
                        let isOn = opt == selection
                        Text(label(opt))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(isOn ? Palette.onAction : Palette.textSecondary)
                            .padding(.horizontal, 14).padding(.vertical, 9)
                            .background(
                                RoundedRectangle(cornerRadius: 11)
                                    .fill(isOn ? Palette.secondary : Palette.bgSecondary)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 11)
                                    .stroke(isOn ? Palette.secondary : Palette.border, lineWidth: 1)
                            )
                            .onTapGesture {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                    selection = opt
                                }
                            }
                    }
                }
            }
        }
    }
}

/// Small stat pill.
struct StatPill: View {
    let icon: String
    let value: String
    let caption: String
    var tint: Color = Palette.primary
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(tint)
            Text(value)
                .font(.system(size: 17, weight: .heavy))
                .foregroundColor(Palette.title)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(caption)
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(Palette.textMuted)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14).fill(Palette.bgSecondary))
    }
}

/// A bordered toggle row.
struct CheckRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var icon: String = "checkmark"
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { isOn.toggle() }
        }) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(isOn ? Palette.ok : Palette.bgSecondary)
                        .frame(width: 34, height: 34)
                    Image(systemName: isOn ? "checkmark" : icon)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(isOn ? .white : Palette.textMuted)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(Palette.title)
                    Text(subtitle).font(.system(size: 12)).foregroundColor(Palette.textSecondary)
                }
                Spacer()
                Image(systemName: isOn ? "circle.fill" : "circle")
                    .foregroundColor(isOn ? Palette.ok : Palette.border)
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(Palette.card))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Number helpers

func trimNum(_ v: Double) -> String {
    if v == v.rounded() { return String(Int(v)) }
    return String(format: "%.2f", v)
}
func fmt(_ v: Double, _ digits: Int = 1) -> String {
    String(format: "%.\(digits)f", v)
}
