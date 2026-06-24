//
//  CoatsTab.swift
//  BuildingCoat
//
//  Coat System, Mesh & Reinforcement, Material per Coat, Layer Scheduler,
//  Substrate Prep, Finish Texture.
//

import SwiftUI

// MARK: - Hub

struct CoatsTab: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    BigHeader(title: "Coat System", subtitle: "The facade pie — layer by layer.", icon: "square.stack.3d.up.fill")
                    if store.walls.isEmpty {
                        EmptyWallsCard()
                    } else {
                        WallSelectorCard()
                        if let wall = store.selectedWall {
                            crossSection(wall)
                            VStack(spacing: 10) {
                                ToolRow(icon: "square.stack.3d.up.fill", title: "Coat System", subtitle: "\(wall.coats.count) coats · \(trimNum(wall.totalThicknessMM)) mm", tint: Palette.primary, hot: true) { CoatSystemView(wallID: wall.id) }
                                ToolRow(icon: "square.grid.3x3.fill", title: "Mesh & Reinforcement", subtitle: "\(fmt(wall.meshArea)) m² mesh", tint: Palette.secondary, hot: true) { MeshView(wallID: wall.id) }
                                ToolRow(icon: "shippingbox.fill", title: "Material per Coat", subtitle: "\(wall.totalBags) bags total", tint: Palette.action, hot: true) { MaterialPerCoatView(wallID: wall.id) }
                                ToolRow(icon: "hourglass", title: "Layer Scheduler", subtitle: "Cure timers & locks", tint: Palette.warn) { LayerSchedulerView(wallID: wall.id) }
                                ToolRow(icon: "wrench.fill", title: "Substrate Prep", subtitle: "\(wall.prep.done)/4 done", tint: Palette.primary) { SubstratePrepView(wallID: wall.id) }
                                ToolRow(icon: "paintbrush.fill", title: "Finish Texture", subtitle: wall.finish.texture.rawValue, tint: Palette.secondary) { FinishTextureView(wallID: wall.id) }
                            }
                        }
                    }
                    Color.clear.frame(height: 92)
                }
                .padding(.horizontal, 18).padding(.top, 8)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationBarTitle("Coats", displayMode: .inline)
            .navigationBarItems(trailing: SettingsGearLink())
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear { BCNav.configure() }
    }

    private func crossSection(_ wall: Wall) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            LayeredWallView(coats: wall.coats, meshEnabled: wall.meshEnabled).frame(height: 140)
            HStack(spacing: 10) {
                StatPill(icon: "square.stack.3d.up.fill", value: "\(wall.coats.count)", caption: "Coats")
                StatPill(icon: "arrow.up.and.down", value: "\(trimNum(wall.totalThicknessMM))", caption: "mm total", tint: Palette.action)
                StatPill(icon: "shippingbox.fill", value: "\(wall.totalBags)", caption: "Bags", tint: Palette.secondary)
            }
        }
        .coatCard()
    }
}

// MARK: - Coat System (screen 03)

struct CoatSystemView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Coat System") {
                    BigHeader(title: "Define the coats and thicknesses.",
                              subtitle: "Mark which coat carries the mesh.", icon: "square.stack.3d.up.fill")

                    LayeredWallView(coats: wall.wrappedValue.coats, meshEnabled: wall.wrappedValue.meshEnabled).frame(height: 150)

                    // preset
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(icon: "square.on.square", text: "System Preset")
                        ChipPicker(title: "", options: CoatSystemType.allCases, label: { $0.rawValue }, selection: Binding(
                            get: { wall.wrappedValue.systemType },
                            set: { newVal in
                                wall.wrappedValue.systemType = newVal
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                    wall.wrappedValue.coats = AppStore.defaultCoats(for: newVal)
                                }
                            }))
                    }
                    .coatCard()

                    // coats
                    ForEach(wall.coats) { $coat in
                        coatEditor($coat, wall: wall)
                    }

                    Menu {
                        ForEach(CoatKind.allCases) { k in
                            Button(action: { addCoat(k, wall) }) { Label(k.rawValue, systemImage: "plus") }
                        }
                    } label: {
                        Label("Add Coat", systemImage: "plus.circle.fill")
                            .font(.system(size: 15, weight: .bold)).foregroundColor(Palette.primary)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Palette.bgSecondary))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1))
                    }

                    HStack(spacing: 12) {
                        Button(action: { normalizeOrders(wall); popToast($toast, "System applied") }) {
                            Label("Apply System", systemImage: "checkmark.circle.fill")
                        }.buttonStyle(PrimaryButtonStyle())
                        Button(action: { popToast($toast, "System kept") }) {
                            Label("Keep", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: { wall.wrappedValue.coats = []; popToast($toast, "Cleared") }) {
                            Label("Clear", systemImage: "xmark.circle")
                        }.buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: MeshView(wallID: wallID)) {
                            HStack { Text("Open Mesh"); Image(systemName: "arrow.right") }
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

    private func coatEditor(_ coat: Binding<Coat>, wall: Binding<Wall>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle().fill(coat.wrappedValue.kind.color).frame(width: 18, height: 18)
                    .overlay(Circle().stroke(Palette.border, lineWidth: 1))
                Text(coat.wrappedValue.kind.rawValue).font(.system(size: 16, weight: .heavy)).foregroundColor(Palette.title)
                Spacer()
                Text("Order \(coat.wrappedValue.order)").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textMuted)
                Button(action: { wall.wrappedValue.coats.removeAll { $0.id == coat.wrappedValue.id } }) {
                    Image(systemName: "trash").foregroundColor(Palette.defect)
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Thickness").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                    Spacer()
                    Text("\(trimNum(coat.wrappedValue.thicknessMM)) mm").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.primary)
                }
                Slider(value: coat.thicknessMM, in: 1...25, step: 0.5).accentColor(Palette.primary)
            }
            HStack(spacing: 10) {
                Stepper("Order \(coat.wrappedValue.order)", value: coat.order, in: 1...6)
                    .font(.system(size: 12, weight: .semibold)).foregroundColor(Palette.textSecondary)
            }
            CheckRow(title: "Mesh Layer", subtitle: "Embed reinforcing mesh here", isOn: coat.hasMesh, icon: "square.grid.3x3")
        }
        .coatCard()
    }

    private func addCoat(_ kind: CoatKind, _ wall: Binding<Wall>) {
        let order = (wall.wrappedValue.coats.map { $0.order }.max() ?? 0) + 1
        wall.wrappedValue.coats.append(Coat(kind: kind, order: order))
    }
    private func normalizeOrders(_ wall: Binding<Wall>) {
        let sorted = wall.wrappedValue.coats.sorted { $0.order < $1.order }
        var arr = sorted
        for i in arr.indices { arr[i].order = i + 1 }
        wall.wrappedValue.coats = arr
    }
}

// MARK: - Mesh & Reinforcement (screen 04)

struct MeshView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Mesh & Reinforcement") {
                    BigHeader(title: "Embed mesh and reinforce corners.",
                              subtitle: "Overlaps and corner patches stop cracking.", icon: "square.grid.3x3.fill", tint: Palette.secondary)

                    ZStack {
                        RoundedRectangle(cornerRadius: 16).fill(Palette.plaster).frame(height: 120)
                        MeshPattern(spacing: 14).stroke(Palette.mesh, lineWidth: 2.5).frame(height: 110).padding(.horizontal, 10)
                            .opacity(wall.wrappedValue.meshEnabled ? 1 : 0.15)
                    }
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 14) {
                        CheckRow(title: "Embed Mesh in Base Coat", subtitle: "Reinforce the whole field", isOn: wall.meshEnabled, icon: "square.grid.3x3")
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Overlap").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                                Spacer()
                                Text("\(trimNum(wall.wrappedValue.meshOverlapCM)) cm").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.primary)
                            }
                            Slider(value: wall.meshOverlapCM, in: 5...20, step: 1).accentColor(Palette.secondary)
                        }
                        Stepper("Corner patches: \(wall.wrappedValue.cornerPatches)", value: wall.cornerPatches, in: 0...30)
                            .font(.system(size: 13, weight: .semibold)).foregroundColor(Palette.textPrimary)
                        Stepper("Crack zones: \(wall.wrappedValue.crackZones)", value: wall.crackZones, in: 0...30)
                            .font(.system(size: 13, weight: .semibold)).foregroundColor(Palette.textPrimary)
                    }
                    .coatCard()

                    VStack(spacing: 10) {
                        meshRow("Field mesh + overlaps", "\(fmt(wall.wrappedValue.meshArea)) m²", Palette.primary)
                        meshRow("Corner patches", "\(wall.wrappedValue.cornerPatches) × beads", Palette.secondary)
                        meshRow("Crack stitch zones", "\(wall.wrappedValue.crackZones)", Palette.warn)
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "Mesh set") }) { Label("Set Mesh", systemImage: "checkmark.circle.fill") }
                            .buttonStyle(PrimaryButtonStyle())
                        NavigationLink(destination: MaterialPerCoatView(wallID: wallID)) {
                            HStack { Text("Material"); Image(systemName: "arrow.right") }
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
    private func meshRow(_ t: String, _ v: String, _ c: Color) -> some View {
        HStack {
            Image(systemName: "square.grid.3x3.fill").foregroundColor(c).frame(width: 22)
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
            Spacer()
            Text(v).font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.title)
        }
    }
}

// MARK: - Material per Coat (screen 05)

struct MaterialPerCoatView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Material per Coat") {
                    BigHeader(title: "Calculate mix per coat.",
                              subtitle: "Bags by layer + substrate primer.", icon: "shippingbox.fill", tint: Palette.action)

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "slider.horizontal.3", text: "Inputs")
                        NumberField(title: "Bag size", value: wall.bagSizeKg, suffix: "kg")
                        HStack {
                            Text("Order area").font(.system(size: 13, weight: .semibold)).foregroundColor(Palette.textSecondary)
                            Spacer()
                            Text("\(fmt(wall.wrappedValue.orderArea, 2)) m²").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.primary)
                        }
                    }
                    .coatCard()

                    ForEach(wall.wrappedValue.coats.sorted { $0.order < $1.order }) { coat in
                        let m = wall.wrappedValue.mix(for: coat)
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Circle().fill(coat.kind.color).frame(width: 14, height: 14)
                                Text(coat.kind.rawValue).font(.system(size: 15, weight: .bold)).foregroundColor(Palette.title)
                                Spacer()
                                Text("\(trimNum(coat.thicknessMM)) mm").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textMuted)
                            }
                            HStack(spacing: 10) {
                                StatPill(icon: "scalemass.fill", value: "\(Int(m.kg))", caption: "kg dry mix", tint: Palette.primary)
                                StatPill(icon: "shippingbox.fill", value: "\(m.bags)", caption: "bags", tint: Palette.action)
                                StatPill(icon: "square.fill", value: "\(trimNum(coat.kind.coveragePerMM))", caption: "kg/m²/mm", tint: Palette.secondary)
                            }
                        }
                        .coatCard()
                    }

                    VStack(spacing: 10) {
                        totalRow("Total dry mix", "\(Int(wall.wrappedValue.totalMixKg)) kg", Palette.primary)
                        totalRow("Total bags (round up)", "\(wall.wrappedValue.totalBags)", Palette.action, bold: true)
                        totalRow("Substrate primer", "\(fmt(wall.wrappedValue.primerLitres)) L", Palette.secondary)
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "Mix calculated") }) { Label("Calculate Mix", systemImage: "function") }
                            .buttonStyle(PrimaryButtonStyle())
                        NavigationLink(destination: WeatherWindowView(wallID: wallID)) {
                            HStack { Text("Weather"); Image(systemName: "arrow.right") }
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
    private func totalRow(_ t: String, _ v: String, _ c: Color, bold: Bool = false) -> some View {
        HStack {
            Text(t).font(.system(size: 14, weight: bold ? .heavy : .semibold)).foregroundColor(Palette.textPrimary)
            Spacer()
            Text(v).font(.system(size: 16, weight: .heavy)).foregroundColor(c)
        }
    }
}

// MARK: - Layer Scheduler (screen 07)

struct LayerSchedulerView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var now = Date()
    @State private var toast: String?
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Layer Scheduler") {
                    BigHeader(title: "Respect drying time between coats.",
                              subtitle: "Next coat unlocks when the timer ends.", icon: "hourglass", tint: Palette.warn)

                    let sorted = wall.wrappedValue.coats.sorted { $0.order < $1.order }
                    ForEach(Array(sorted.enumerated()), id: \.element.id) { idx, coat in
                        coatScheduleCard(coat: coat, index: idx, prior: idx > 0 ? sorted[idx-1] : nil, wall: wall)
                    }

                    NavigationLink(destination: BeadsView(wallID: wallID)) {
                        HStack { Text("Open Corner & Beads"); Image(systemName: "arrow.right") }
                            .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Palette.primary))
                    }
                }
                .bcToast($toast)
                .onReceive(ticker) { t in now = t }
            } else { Text("Wall not found") }
        }
    }

    private func coatScheduleCard(coat: Coat, index: Int, prior: Coat?, wall: Binding<Wall>) -> some View {
        let priorReady = prior == nil || (prior!.cureStartedAt != nil && prior!.isCured)
        let locked = !priorReady
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle().fill(coat.kind.color).frame(width: 16, height: 16)
                Text(coat.kind.rawValue).font(.system(size: 16, weight: .heavy)).foregroundColor(Palette.title)
                Spacer()
                statusBadge(coat: coat, locked: locked)
            }
            HStack {
                Text("Cure time").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                Spacer()
                Text("\(trimNum(coat.cureHours)) h").font(.system(size: 13, weight: .heavy)).foregroundColor(Palette.primary)
            }
            Slider(value: bindingCureHours(coat: coat, wall: wall), in: 4...96, step: 2).accentColor(Palette.warn)

            if let end = coat.cureEndsAt, coat.isCuring {
                let remaining = max(0, end.timeIntervalSince(now))
                ProgressView(value: 1 - remaining / (coat.cureHours * 3600))
                    .accentColor(Palette.warn)
                Text("Unlocks in \(timeString(remaining))").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.warn)
            } else if coat.isCured {
                Label("Cured — apply next coat", systemImage: "checkmark.seal.fill")
                    .font(.system(size: 12, weight: .bold)).foregroundColor(Palette.ok)
            }

            if locked {
                Label("Locked until \(prior?.kind.short ?? "previous") coat cures", systemImage: "lock.fill")
                    .font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textMuted)
            } else if coat.cureStartedAt == nil {
                Button(action: { startCure(coat: coat, wall: wall) }) {
                    Label("Start Cure", systemImage: "play.circle.fill")
                }.buttonStyle(PrimaryButtonStyle(fill: Palette.warn, fg: Palette.onSecondary))
            } else {
                Button(action: { resetCure(coat: coat, wall: wall) }) {
                    Label("Reset Timer", systemImage: "arrow.counterclockwise")
                }.buttonStyle(SecondaryButtonStyle())
            }
        }
        .coatCard()
        .opacity(locked ? 0.7 : 1)
    }

    private func statusBadge(coat: Coat, locked: Bool) -> some View {
        let (text, color): (String, Color) = {
            if locked { return ("Locked", Palette.textMuted) }
            if coat.isCured { return ("Cured", Palette.ok) }
            if coat.isCuring { return ("Curing", Palette.warn) }
            return ("Ready", Palette.primary)
        }()
        return Text(text).font(.system(size: 11, weight: .heavy)).foregroundColor(.white)
            .padding(.horizontal, 9).padding(.vertical, 4).background(Capsule().fill(color))
    }

    private func bindingCureHours(coat: Coat, wall: Binding<Wall>) -> Binding<Double> {
        Binding(
            get: { coat.cureHours },
            set: { v in if let i = wall.wrappedValue.coats.firstIndex(where: { $0.id == coat.id }) { wall.wrappedValue.coats[i].cureHours = v } }
        )
    }
    private func startCure(coat: Coat, wall: Binding<Wall>) {
        guard let i = wall.wrappedValue.coats.firstIndex(where: { $0.id == coat.id }) else { return }
        let start = Date()
        wall.wrappedValue.coats[i].cureStartedAt = start
        wall.wrappedValue.status = .curing
        let end = start.addingTimeInterval(coat.cureHours * 3600)
        NotificationManager.shared.scheduleCureDone(wallTitle: wall.wrappedValue.title, coatName: coat.kind.rawValue,
                                                    fireDate: end, id: "cure-\(coat.id.uuidString)")
        popToast($toast, "Cure started — reminder set")
    }
    private func resetCure(coat: Coat, wall: Binding<Wall>) {
        guard let i = wall.wrappedValue.coats.firstIndex(where: { $0.id == coat.id }) else { return }
        wall.wrappedValue.coats[i].cureStartedAt = nil
        NotificationManager.shared.cancel(id: "cure-\(coat.id.uuidString)")
        popToast($toast, "Timer reset")
    }
    private func timeString(_ s: TimeInterval) -> String {
        let h = Int(s) / 3600, m = (Int(s) % 3600) / 60, sec = Int(s) % 60
        if h > 0 { return "\(h)h \(m)m" }
        if m > 0 { return "\(m)m \(sec)s" }
        return "\(sec)s"
    }
}

// MARK: - Substrate Prep (screen 09)

struct SubstratePrepView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Substrate Prep") {
                    BigHeader(title: "Prepare the substrate for good adhesion.",
                              subtitle: "All four gates = render holds.", icon: "wrench.fill")

                    HStack {
                        ReadinessRing(value: Double(wall.wrappedValue.prep.done) / 4, size: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(wall.wrappedValue.prep.ready ? "Substrate ready" : "Prep in progress")
                                .font(.system(size: 16, weight: .heavy)).foregroundColor(Palette.title)
                            Text("\(wall.wrappedValue.prep.done) of 4 gates complete")
                                .font(.system(size: 13)).foregroundColor(Palette.textSecondary)
                        }
                        Spacer()
                    }
                    .coatCard()

                    VStack(spacing: 10) {
                        CheckRow(title: "Clean", subtitle: "Dust, grease, loose material removed", isOn: wall.prep.cleaned, icon: "sparkles")
                        CheckRow(title: "Primer / Key", subtitle: "Bonding coat or spatterdash applied", isOn: wall.prep.primed, icon: "paintbrush.fill")
                        CheckRow(title: "Dampen", subtitle: "Wet down absorbent substrate", isOn: wall.prep.dampened, icon: "drop.fill")
                        CheckRow(title: "Repairs", subtitle: "Cracks & holes made good", isOn: wall.prep.repaired, icon: "bandage.fill")
                    }

                    HStack(spacing: 12) {
                        Button(action: {
                            wall.wrappedValue.prep = PrepSpec(cleaned: true, primed: true, dampened: true, repaired: true)
                            popToast($toast, "Marked prepped")
                        }) { Label("Mark Prepped", systemImage: "checkmark.seal.fill") }
                            .buttonStyle(PrimaryButtonStyle())
                        NavigationLink(destination: FinishTextureView(wallID: wallID)) {
                            HStack { Text("Finish"); Image(systemName: "arrow.right") }
                                .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Palette.secondary))
                                .foregroundColor(Palette.onSecondary)
                        }
                    }
                }
                .bcToast($toast)
            } else { Text("Wall not found") }
        }
    }
}

// MARK: - Finish Texture (screen 10)

struct FinishTextureView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?
    private let tools = ["Plastic Float", "Sponge Float", "Spray hopper", "Steel Trowel"]
    private let colors = ["Natural White", "Sand Beige", "Stone Grey", "Warm Ochre", "Cool Slate"]

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Finish Texture") {
                    BigHeader(title: "Choose the top-coat texture and colour.",
                              subtitle: "Grain drives top-coat usage.", icon: "paintbrush.fill", tint: Palette.secondary)

                    // swatch preview
                    ZStack {
                        RoundedRectangle(cornerRadius: 16).fill(swatchColor(wall.wrappedValue.finish.colorName)).frame(height: 100)
                        texturePattern(wall.wrappedValue.finish.texture)
                    }
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))

                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Texture").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                            ForEach(FinishTexture.allCases) { tex in
                                let on = wall.wrappedValue.finish.texture == tex
                                HStack {
                                    Image(systemName: on ? "largecircle.fill.circle" : "circle").foregroundColor(on ? Palette.primary : Palette.border)
                                    Text(tex.rawValue).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.title)
                                    Spacer()
                                    Text("\(trimNum(tex.grainMM)) mm").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textMuted)
                                }
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 11).fill(on ? Palette.primary.opacity(0.10) : Palette.bgSecondary))
                                .onTapGesture {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        wall.wrappedValue.finish.texture = tex
                                        wall.wrappedValue.finish.grainMM = tex.grainMM
                                    }
                                }
                            }
                        }
                        ChipPicker(title: "Colour", options: colors, label: { $0 }, selection: wall.finish.colorName)
                        ChipPicker(title: "Tool", options: tools, label: { $0 }, selection: wall.finish.tool)
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "Finish set") }) { Label("Set Finish", systemImage: "checkmark.circle.fill") }
                            .buttonStyle(PrimaryButtonStyle())
                        NavigationLink(destination: AccessScaffoldView(wallID: wallID)) {
                            HStack { Text("Access"); Image(systemName: "arrow.right") }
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

    private func swatchColor(_ name: String) -> Color {
        switch name {
        case "Sand Beige": return Palette.plaster
        case "Stone Grey": return Color(hex: "#B9C2CC")
        case "Warm Ochre": return Color(hex: "#D9A441")
        case "Cool Slate": return Color(hex: "#7C8AA0")
        default: return Color(hex: "#EFEAE0")
        }
    }
    @ViewBuilder private func texturePattern(_ tex: FinishTexture) -> some View {
        switch tex {
        case .smooth: EmptyView()
        case .floated:
            MeshPattern(spacing: 20).stroke(Color.black.opacity(0.06), lineWidth: 1)
        case .roughcast:
            HStack(spacing: 8) { ForEach(0..<14) { _ in Circle().fill(Color.black.opacity(0.08)).frame(width: 6, height: 6) } }
        case .pebbledash:
            HStack(spacing: 5) { ForEach(0..<22) { i in Circle().fill(Color.black.opacity(0.12)).frame(width: CGFloat(5 + i % 4 * 2)) } }
        }
    }
}
