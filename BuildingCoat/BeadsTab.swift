//
//  BeadsTab.swift
//  BuildingCoat
//
//  Corner & Edge Beads (08), Access & Scaffold (11), Layout Board (14).
//

import SwiftUI

// MARK: - Hub

struct BeadsTab: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    BigHeader(title: "Beads & Layout",
                              subtitle: "Profiles, access and the whole-facade plan.",
                              icon: "ruler.fill", tint: Palette.action)
                    if store.walls.isEmpty {
                        EmptyWallsCard()
                    } else {
                        WallSelectorCard()
                        if let wall = store.selectedWall {
                            beadStrip(wall)
                            VStack(spacing: 10) {
                                ToolRow(icon: "l.square.fill", title: "Corner & Edge Beads",
                                        subtitle: "\(trimNum(wall.beads.total)) m of profile", tint: Palette.action) {
                                    BeadsView(wallID: wall.id)
                                }
                                ToolRow(icon: "person.fill", title: "Access & Scaffold",
                                        subtitle: wall.access.type.rawValue, tint: Palette.primary) {
                                    AccessScaffoldView(wallID: wall.id)
                                }
                                ToolRow(icon: "square.dashed", title: "Layout Board",
                                        subtitle: "\(wall.layout.count) items placed", tint: Palette.secondary) {
                                    LayoutBoardView(wallID: wall.id)
                                }
                            }
                        }
                    }
                    Color.clear.frame(height: 92)
                }
                .padding(.horizontal, 18).padding(.top, 8)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationBarTitle("Beads", displayMode: .inline)
            .navigationBarItems(trailing: SettingsGearLink())
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear { BCNav.configure() }
    }

    private func beadStrip(_ wall: Wall) -> some View {
        HStack(spacing: 10) {
            StatPill(icon: "l.square.fill", value: "\(trimNum(wall.beads.cornerBeadsM))", caption: "Corner m", tint: Palette.action)
            StatPill(icon: "minus.square.fill", value: "\(trimNum(wall.beads.stopBeadsM))", caption: "Stop m", tint: Palette.primary)
            StatPill(icon: "drop.triangle.fill", value: "\(trimNum(wall.beads.bellcastM))", caption: "Bellcast m", tint: Palette.secondary)
        }
        .coatCard()
    }
}

// MARK: - Corner & Edge Beads (screen 08)

struct BeadsView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Corner & Edge Beads") {
                    BigHeader(title: "Add corner, stop and base beads.",
                              subtitle: "Crisp arrises, neat edges, water off the plinth.",
                              icon: "l.square.fill", tint: Palette.action)

                    beadDiagram(wall.wrappedValue)

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "ruler", text: "Profile Lengths")
                        NumberField(title: "Corner Beads (external arrises)", value: wall.beads.cornerBeadsM, suffix: "m")
                        NumberField(title: "Stop Beads (reveals / terminations)", value: wall.beads.stopBeadsM, suffix: "m")
                        NumberField(title: "Bellcast / drip (base)", value: wall.beads.bellcastM, suffix: "m")
                        LabeledField(title: "Lengths / note", placeholder: "e.g. 3 m galvanised lengths", text: wall.beads.note)
                    }
                    .coatCard()

                    VStack(spacing: 10) {
                        beadRow("Corner beads", wall.wrappedValue.beads.cornerBeadsM, Palette.action)
                        beadRow("Stop beads", wall.wrappedValue.beads.stopBeadsM, Palette.primary)
                        beadRow("Bellcast", wall.wrappedValue.beads.bellcastM, Palette.secondary)
                        Divider().background(Palette.divider)
                        HStack {
                            Text("Total profile").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.textPrimary)
                            Spacer()
                            Text("\(trimNum(wall.wrappedValue.beads.total)) m")
                                .font(.system(size: 16, weight: .heavy)).foregroundColor(Palette.title)
                        }
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "Beads set") }) {
                            Label("Set Beads", systemImage: "checkmark.circle.fill")
                        }.buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))
                        Button(action: { popToast($toast, "Beads kept") }) {
                            Label("Keep", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: {
                            wall.wrappedValue.beads = BeadSpec(); popToast($toast, "Fields cleared")
                        }) { Label("Clear Fields", systemImage: "xmark.circle") }
                            .buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: SubstratePrepView(wallID: wallID)) {
                            HStack { Text("Open Substrate Prep"); Image(systemName: "arrow.right") }
                                .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Palette.primary))
                        }
                    }
                }
                .bcToast($toast)
            } else { Text("Wall not found") }
        }
    }

    private func beadRow(_ t: String, _ v: Double, _ c: Color) -> some View {
        HStack {
            Image(systemName: "l.square.fill").foregroundColor(c).frame(width: 22)
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
            Spacer()
            Text("\(trimNum(v)) m").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.title)
        }
    }

    private func beadDiagram(_ wall: Wall) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16).fill(Palette.plaster).frame(height: 130)
            // external corner bead (left vertical) + bellcast (bottom)
            HStack {
                Rectangle().fill(Palette.action).frame(width: 6)
                    .opacity(wall.beads.cornerBeadsM > 0 ? 1 : 0.2)
                Spacer()
            }
            .frame(height: 130)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            VStack {
                Spacer()
                Rectangle().fill(Palette.secondary).frame(height: 7)
                    .opacity(wall.beads.bellcastM > 0 ? 1 : 0.2)
            }
            .frame(height: 130)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            // stop bead near a reveal (right)
            HStack {
                Spacer()
                Rectangle().fill(Palette.primary).frame(width: 6)
                    .opacity(wall.beads.stopBeadsM > 0 ? 1 : 0.2)
                    .padding(.trailing, 34)
            }
            .frame(height: 130)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            Image(systemName: "rectangle.portrait.fill")
                .font(.system(size: 40)).foregroundColor(Palette.bgSecondary)
                .offset(x: 52)
        }
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))
    }
}

// MARK: - Access & Scaffold (screen 11)

struct AccessScaffoldView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Access & Scaffold") {
                    BigHeader(title: "Plan access for the facade height.",
                              subtitle: "Reach the whole face safely, in one go.",
                              icon: "person.fill", tint: Palette.primary)

                    scaffoldDiagram(wall.wrappedValue)

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "arrow.up", text: "Access")
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Access Type").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                            ForEach(AccessType.allCases) { t in
                                let on = wall.wrappedValue.access.type == t
                                HStack {
                                    Image(systemName: on ? "largecircle.fill.circle" : "circle")
                                        .foregroundColor(on ? Palette.primary : Palette.border)
                                    Text(t.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.title)
                                    Spacer()
                                }
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 11).fill(on ? Palette.primary.opacity(0.10) : Palette.bgSecondary))
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { wall.wrappedValue.access.type = t }
                                }
                            }
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Lift / working height").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                                Spacer()
                                Text("\(trimNum(wall.wrappedValue.access.liftHeight)) m").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.primary)
                            }
                            Slider(value: wall.access.liftHeight, in: 1...20, step: 0.5).accentColor(Palette.primary)
                        }
                        Stepper("Reach zones / lifts: \(wall.wrappedValue.access.reachZones)", value: wall.access.reachZones, in: 1...12)
                            .font(.system(size: 13, weight: .semibold)).foregroundColor(Palette.textPrimary)
                        CheckRow(title: "Safety checked", subtitle: "Ties, guard-rails, base plates, ground firm",
                                 isOn: wall.access.safetyChecked, icon: "checkmark.shield.fill")
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: {
                            wall.wrappedValue.access.safetyChecked = true; popToast($toast, "Access set")
                        }) { Label("Set Access", systemImage: "checkmark.circle.fill") }
                            .buttonStyle(PrimaryButtonStyle())
                        Button(action: { popToast($toast, "Access kept") }) {
                            Label("Keep", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: {
                            wall.wrappedValue.access = AccessSpec(); popToast($toast, "Fields cleared")
                        }) { Label("Clear Fields", systemImage: "xmark.circle") }
                            .buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: MaterialListView(wallID: wallID)) {
                            HStack { Text("Open Material List"); Image(systemName: "arrow.right") }
                                .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Palette.action))
                        }
                    }
                }
                .bcToast($toast)
            } else { Text("Wall not found") }
        }
    }

    private func scaffoldDiagram(_ wall: Wall) -> some View {
        GeometryReader { geo in
            let zones = max(1, wall.access.reachZones)
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 16).fill(Palette.bgSecondary)
                // facade
                RoundedRectangle(cornerRadius: 10).fill(Palette.plaster)
                    .padding(.horizontal, 26).padding(.vertical, 12)
                // scaffold lifts
                VStack(spacing: (geo.size.height - 24) / CGFloat(zones + 1)) {
                    ForEach(0..<zones, id: \.self) { _ in
                        Rectangle().fill(Palette.primary.opacity(0.75)).frame(height: 3)
                    }
                }
                .padding(.horizontal, 18).padding(.top, 16)
                // standards
                HStack {
                    Rectangle().fill(Palette.primary).frame(width: 4)
                    Spacer()
                    Rectangle().fill(Palette.primary).frame(width: 4)
                }
                .padding(.horizontal, 18).padding(.vertical, 8)
                Image(systemName: "person.fill")
                    .font(.system(size: 22)).foregroundColor(Palette.title)
                    .padding(.bottom, 14)
            }
        }
        .frame(height: 140)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))
    }
}

// MARK: - Layout Board (screen 14)

struct LayoutBoardView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var selectedKind: LayoutKind = .zone
    @State private var snap = true
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Layout Board") {
                    BigHeader(title: "See the whole facade in one plan.",
                              subtitle: "Tap to drop items, drag to place.",
                              icon: "square.dashed", tint: Palette.secondary)

                    canvas(wall)

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "square.grid.2x2.fill", text: "Place")
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Item").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                            HStack(spacing: 8) {
                                ForEach(LayoutKind.allCases) { k in
                                    let on = selectedKind == k
                                    VStack(spacing: 5) {
                                        Image(systemName: k.icon).font(.system(size: 16, weight: .bold))
                                            .foregroundColor(on ? .white : k.color)
                                        Text(k.rawValue).font(.system(size: 9, weight: .bold))
                                            .foregroundColor(on ? .white : Palette.textSecondary)
                                            .lineLimit(1).minimumScaleFactor(0.7)
                                    }
                                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(RoundedRectangle(cornerRadius: 11).fill(on ? k.color : Palette.bgSecondary))
                                    .onTapGesture { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedKind = k } }
                                }
                            }
                        }
                        Toggle(isOn: $snap) {
                            Text("Snap to grid").font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
                        }.toggleStyle(SwitchToggleStyle(tint: Palette.primary))
                        LabeledField(title: "Notes", placeholder: "layout note", text: wall.canvasNote)
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "Layout placed") }) {
                            Label("Place Items", systemImage: "hand.tap.fill")
                        }.buttonStyle(PrimaryButtonStyle(fill: Palette.secondary, fg: Palette.onSecondary))
                        Button(action: { popToast($toast, "Layout kept") }) {
                            Label("Keep", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: { wall.wrappedValue.layout = []; popToast($toast, "Canvas cleared") }) {
                            Label("Clear Fields", systemImage: "xmark.circle")
                        }.buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: WallDetailView(wallID: wallID)) {
                            HStack { Text("Open Wall Detail"); Image(systemName: "arrow.right") }
                                .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Palette.primary))
                        }
                    }
                }
                .bcToast($toast)
            } else { Text("Wall not found") }
        }
    }

    private func canvas(_ wall: Binding<Wall>) -> some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 16).fill(Palette.plaster.opacity(0.5))
                // grid
                Path { p in
                    let step: CGFloat = 28
                    var x: CGFloat = step
                    while x < geo.size.width { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: geo.size.height)); x += step }
                    var y: CGFloat = step
                    while y < geo.size.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: geo.size.width, y: y)); y += step }
                }
                .stroke(Palette.primary.opacity(0.10), lineWidth: 1)

                ForEach(wall.wrappedValue.layout) { item in
                    layoutChip(item)
                        .position(x: geo.size.width * CGFloat(item.x), y: geo.size.height * CGFloat(item.y))
                        .gesture(
                            DragGesture()
                                .onChanged { v in
                                    update(wall, id: item.id,
                                           x: clampNorm(v.location.x / geo.size.width),
                                           y: clampNorm(v.location.y / geo.size.height))
                                }
                                .onEnded { _ in if snap { snapItem(wall, id: item.id) } }
                        )
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0).onEnded { v in
                    let loc = v.location
                    var nx = clampNorm(loc.x / geo.size.width)
                    var ny = clampNorm(loc.y / geo.size.height)
                    if snap { nx = (nx * 12).rounded() / 12; ny = (ny * 12).rounded() / 12 }
                    wall.wrappedValue.layout.append(LayoutItem(kind: selectedKind, x: Double(nx), y: Double(ny)))
                }
            )
        }
        .frame(height: 230)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))
    }

    private func layoutChip(_ item: LayoutItem) -> some View {
        VStack(spacing: 2) {
            Image(systemName: item.kind.icon).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
        }
        .frame(width: 34, height: 34)
        .background(Circle().fill(item.kind.color))
        .overlay(Circle().stroke(Color.white, lineWidth: 2))
        .shadow(color: .black.opacity(0.25), radius: 3)
        .onLongPressGesture { removeItem(item) }
    }

    private func clampNorm(_ v: CGFloat) -> CGFloat { min(0.97, max(0.03, v)) }

    private func update(_ wall: Binding<Wall>, id: UUID, x: CGFloat, y: CGFloat) {
        if let i = wall.wrappedValue.layout.firstIndex(where: { $0.id == id }) {
            wall.wrappedValue.layout[i].x = Double(x); wall.wrappedValue.layout[i].y = Double(y)
        }
    }
    private func snapItem(_ wall: Binding<Wall>, id: UUID) {
        if let i = wall.wrappedValue.layout.firstIndex(where: { $0.id == id }) {
            wall.wrappedValue.layout[i].x = (wall.wrappedValue.layout[i].x * 12).rounded() / 12
            wall.wrappedValue.layout[i].y = (wall.wrappedValue.layout[i].y * 12).rounded() / 12
        }
    }
    private func removeItem(_ item: LayoutItem) {
        if let wall = store.binding(for: wallID) {
            wall.wrappedValue.layout.removeAll { $0.id == item.id }
        }
    }
}
