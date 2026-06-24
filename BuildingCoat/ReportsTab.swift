//
//  ReportsTab.swift
//  BuildingCoat
//
//  Material List (12), Cost Estimate (13), Approval Signoff (17),
//  Reports & Export (19).
//

import SwiftUI

private func currentUnits() -> Units {
    Units(rawValue: UserDefaults.standard.string(forKey: "bc_units") ?? "Metric") ?? .metric
}

// MARK: - Hub

struct ReportsTab: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    BigHeader(title: "Reports & Sign-off",
                              subtitle: "Material lists, costs, approval and PDF export.",
                              icon: "doc.text.fill")
                    if store.walls.isEmpty {
                        EmptyWallsCard()
                    } else {
                        WallSelectorCard()
                        if let wall = store.selectedWall {
                            HStack(spacing: 10) {
                                StatPill(icon: "shippingbox.fill", value: "\(wall.totalBags)", caption: "Bags", tint: Palette.action)
                                StatPill(icon: "dollarsign.circle.fill", value: "\(wall.cost.symbol)\(Int(wall.costTotal))", caption: "Est. total", tint: Palette.primary)
                                StatPill(icon: "checkmark.seal.fill", value: wall.signoff == nil ? "—" : wall.signoff!.decision.rawValue.prefix(4).description, caption: "Signoff", tint: Palette.ok)
                            }
                            .coatCard()
                            VStack(spacing: 10) {
                                ToolRow(icon: "list.bullet", title: "Material List",
                                        subtitle: "Mix, mesh, beads, finish", tint: Palette.primary) {
                                    MaterialListView(wallID: wall.id)
                                }
                                ToolRow(icon: "dollarsign.circle.fill", title: "Cost Estimate",
                                        subtitle: "\(wall.cost.symbol)\(fmt(wall.costTotal)) total", tint: Palette.action) {
                                    CostEstimateView(wallID: wall.id)
                                }
                                ToolRow(icon: "signature", title: "Approval Signoff",
                                        subtitle: wall.signoff == nil ? "Not signed" : wall.signoff!.decision.rawValue, tint: Palette.ok) {
                                    ApprovalSignoffView(wallID: wall.id)
                                }
                                ToolRow(icon: "square.and.arrow.up", title: "Reports & Export",
                                        subtitle: "Build report / PDF", tint: Palette.secondary, hot: true) {
                                    ReportsExportView()
                                }
                            }
                        }
                    }
                    Color.clear.frame(height: 92)
                }
                .padding(.horizontal, 18).padding(.top, 8)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationBarTitle("Reports", displayMode: .inline)
            .navigationBarItems(trailing: SettingsGearLink())
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear { BCNav.configure() }
    }
}

// MARK: - Material List (screen 12)

struct MaterialListView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                let w = wall.wrappedValue
                let u = currentUnits()
                DetailScaffold(title: "Material List") {
                    BigHeader(title: "Full render material list.",
                              subtitle: "Everything to buy for this facade.",
                              icon: "list.bullet", tint: Palette.primary)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(icon: "shippingbox.fill", text: "Mix by Coat")
                        ForEach(w.coats.sorted { $0.order < $1.order }) { c in
                            let m = w.mix(for: c)
                            lineRow(c.kind.rawValue, "\(m.bags) bag(s) · \(Int(m.kg)) kg", c.kind.color)
                        }
                        Divider().background(Palette.divider)
                        lineRow("Total mix", "\(w.totalBags) bags", Palette.action, bold: true)
                        lineRow("Substrate primer", "\(fmt(w.primerLitres)) L", Palette.secondary)
                    }
                    .coatCard()

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(icon: "square.grid.3x3.fill", text: "Mesh & Beads", tint: Palette.secondary)
                        lineRow("Reinforcing mesh", "\(fmt(w.meshArea)) \(u.area)", Palette.secondary)
                        lineRow("Corner patches", "\(w.cornerPatches)", Palette.secondary)
                        lineRow("Corner beads", "\(trimNum(w.beads.cornerBeadsM)) m", Palette.action)
                        lineRow("Stop beads", "\(trimNum(w.beads.stopBeadsM)) m", Palette.primary)
                        lineRow("Bellcast", "\(trimNum(w.beads.bellcastM)) m", Palette.secondary)
                    }
                    .coatCard()

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(icon: "paintbrush.fill", text: "Finish", tint: Palette.action)
                        lineRow("Top-coat texture", w.finish.texture.rawValue, Palette.primary)
                        lineRow("Grain", "\(trimNum(w.finish.grainMM)) mm", Palette.textSecondary)
                        lineRow("Colour", w.finish.colorName, Palette.textSecondary)
                        lineRow("Net area to finish", "\(fmt(w.netArea)) \(u.area)", Palette.primary)
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "List built") }) { Label("Build List", systemImage: "checkmark.circle.fill") }
                            .buttonStyle(PrimaryButtonStyle())
                        Button(action: { popToast($toast, "List kept") }) { Label("Keep", systemImage: "tray.and.arrow.down.fill") }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    NavigationLink(destination: CostEstimateView(wallID: wallID)) {
                        HStack { Text("Open Cost Estimate"); Image(systemName: "arrow.right") }
                            .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Palette.action))
                    }
                }
                .bcToast($toast)
            } else { Text("Wall not found") }
        }
    }

    private func lineRow(_ t: String, _ v: String, _ c: Color, bold: Bool = false) -> some View {
        HStack {
            Circle().fill(c).frame(width: 8, height: 8)
            Text(t).font(.system(size: 14, weight: bold ? .heavy : .semibold)).foregroundColor(Palette.textPrimary)
            Spacer()
            Text(v).font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.title)
        }
    }
}

// MARK: - Cost Estimate (screen 13)

struct CostEstimateView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?
    private let currencies = ["USD", "EUR", "GBP", "PLN", "UAH"]

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                content(wall)
            } else { Text("Wall not found") }
        }
    }

    private func content(_ wall: Binding<Wall>) -> some View {
        let cur = wall.wrappedValue.cost.symbol
        return DetailScaffold(title: "Cost Estimate") {
                    BigHeader(title: "Add up mix, mesh and finish.",
                              subtitle: "A clear figure for the client and the buy.",
                              icon: "dollarsign.circle.fill", tint: Palette.action)

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "slider.horizontal.3", text: "Unit Prices")
                        ChipPicker(title: "Currency", options: currencies, label: { $0 }, selection: wall.cost.currency)
                        NumberField(title: "Mix price / bag", value: wall.cost.mixPricePerBag, suffix: cur)
                        NumberField(title: "Mesh price / m²", value: wall.cost.meshPricePerM2, suffix: cur)
                        NumberField(title: "Bead price / m", value: wall.cost.beadPricePerM, suffix: cur)
                        NumberField(title: "Finish price / m²", value: wall.cost.finishPricePerM2, suffix: cur)
                        NumberField(title: "Labour / m²", value: wall.cost.laborPerM2, suffix: cur)
                        NumberField(title: "Access / scaffold", value: wall.cost.accessCost, suffix: cur)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Contingency").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                                Spacer()
                                Text("\(trimNum(wall.wrappedValue.cost.contingencyPct)) %").font(.system(size: 14, weight: .heavy)).foregroundColor(Palette.primary)
                            }
                            Slider(value: wall.cost.contingencyPct, in: 0...30, step: 1).accentColor(Palette.action)
                        }
                    }
                    .coatCard()

                    VStack(spacing: 10) {
                        Group {
                            costRow("Mix", wall.wrappedValue.mixCost, cur, Palette.primary)
                            costRow("Mesh", wall.wrappedValue.meshCost, cur, Palette.secondary)
                            costRow("Beads", wall.wrappedValue.beadsCost, cur, Palette.action)
                            costRow("Finish", wall.wrappedValue.finishCost, cur, Palette.primary)
                            costRow("Labour", wall.wrappedValue.laborCost, cur, Palette.textSecondary)
                            costRow("Access", wall.wrappedValue.accessCostValue, cur, Palette.textSecondary)
                        }
                        Divider().background(Palette.divider)
                        costRow("Subtotal", wall.wrappedValue.costSubtotal, cur, Palette.textPrimary)
                        costRow("Contingency", wall.wrappedValue.costContingency, cur, Palette.warn)
                        Divider().background(Palette.divider)
                        HStack {
                            Text("TOTAL").font(.system(size: 16, weight: .heavy)).foregroundColor(Palette.title)
                            Spacer()
                            Text("\(cur)\(fmt(wall.wrappedValue.costTotal, 2))").font(.system(size: 20, weight: .heavy)).foregroundColor(Palette.action)
                        }
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { popToast($toast, "Cost: \(cur)\(fmt(wall.wrappedValue.costTotal))") }) {
                            Label("Calculate Cost", systemImage: "function")
                        }.buttonStyle(PrimaryButtonStyle())
                        Button(action: { popToast($toast, "Estimate kept") }) {
                            Label("Keep", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: { wall.wrappedValue.cost = CostSpec(currency: wall.wrappedValue.cost.currency); popToast($toast, "Reset") }) {
                            Label("Clear Fields", systemImage: "xmark.circle")
                        }.buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: LayoutBoardView(wallID: wallID)) {
                            HStack { Text("Open Layout Board"); Image(systemName: "arrow.right") }
                                .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Palette.primary))
                        }
                    }
                }
                .bcToast($toast)
    }

    private func costRow(_ t: String, _ v: Double, _ cur: String, _ c: Color) -> some View {
        HStack {
            Text(t).font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
            Spacer()
            Text("\(cur)\(fmt(v, 2))").font(.system(size: 14, weight: .heavy)).foregroundColor(c)
        }
    }
}

// MARK: - Approval Signoff (screen 17)

struct ApprovalSignoffView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var reviewer = ""
    @State private var decision: SignDecision = .approved
    @State private var comment = ""
    @State private var strokes: [[CGPointCodable]] = []
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Approval Signoff") {
                    BigHeader(title: "Review the evidence and record a decision.",
                              subtitle: "Local sign-off, exportable to PDF.",
                              icon: "signature", tint: Palette.ok)

                    // evidence thumbnails
                    evidenceStrip(wall.wrappedValue)

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "person.crop.circle", text: "Decision")
                        LabeledField(title: "Reviewer", placeholder: "name / role", text: $reviewer)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Decision").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                            HStack(spacing: 8) {
                                ForEach(SignDecision.allCases) { d in
                                    let on = decision == d
                                    Text(d.rawValue).font(.system(size: 13, weight: .bold))
                                        .foregroundColor(on ? .white : d.color)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(RoundedRectangle(cornerRadius: 11).fill(on ? d.color : d.color.opacity(0.12)))
                                        .onTapGesture { withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { decision = d } }
                                }
                            }
                        }
                        LabeledField(title: "Comment", placeholder: "notes / conditions", text: $comment)
                    }
                    .coatCard()

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            SectionTitle(icon: "signature", text: "Signature")
                            Spacer()
                            Button(action: { strokes = [] }) {
                                Label("Clear", systemImage: "trash").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.defect)
                            }
                        }
                        SignaturePad(strokes: $strokes)
                            .frame(height: 160)
                        Text("Sign with your finger").font(.system(size: 11, weight: .semibold)).foregroundColor(Palette.textMuted)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: { approve(wall) }) { Label("Approve Wall", systemImage: "checkmark.seal.fill") }
                            .buttonStyle(PrimaryButtonStyle(fill: Palette.ok, fg: .white))
                        Button(action: { saveSignoff(wall) }) { Label("Keep", systemImage: "tray.and.arrow.down.fill") }
                            .buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: { reviewer = ""; comment = ""; strokes = []; popToast($toast, "Fields cleared") }) {
                            Label("Clear Fields", systemImage: "xmark.circle")
                        }.buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: ReportsExportView()) {
                            HStack { Text("Open Reports"); Image(systemName: "arrow.right") }
                                .font(.system(size: 15, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity).padding(.vertical, 13)
                                .background(RoundedRectangle(cornerRadius: 14).fill(Palette.primary))
                        }
                    }
                }
                .bcToast($toast)
                .onAppear { loadExisting(wall.wrappedValue) }
            } else { Text("Wall not found") }
        }
    }

    private func evidenceStrip(_ wall: Wall) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                if let img = Image.fromData(wall.photoData) {
                    img.resizable().scaledToFill().frame(width: 70, height: 70).clipShape(RoundedRectangle(cornerRadius: 10))
                }
                ForEach(wall.defects) { d in
                    if let img = Image.fromData(d.photoData) {
                        img.resizable().scaledToFill().frame(width: 70, height: 70).clipShape(RoundedRectangle(cornerRadius: 10))
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10).fill(Palette.defect.opacity(0.14)).frame(width: 70, height: 70)
                            Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Palette.defect)
                        }
                    }
                }
                if wall.photoData == nil && wall.defects.isEmpty {
                    Text("No photo evidence yet").font(.system(size: 12)).foregroundColor(Palette.textMuted)
                        .frame(height: 70)
                }
            }
        }
    }

    private func buildSignoff() -> Signoff {
        Signoff(reviewer: reviewer, decision: decision, comment: comment, date: Date(), strokes: strokes)
    }
    private func approve(_ wall: Binding<Wall>) {
        wall.wrappedValue.signoff = buildSignoff()
        if decision == .approved { wall.wrappedValue.status = .completed }
        popToast($toast, "Wall \(decision.rawValue.lowercased())")
    }
    private func saveSignoff(_ wall: Binding<Wall>) {
        wall.wrappedValue.signoff = buildSignoff()
        popToast($toast, "Signoff kept")
    }
    private func loadExisting(_ wall: Wall) {
        guard let s = wall.signoff else { return }
        if reviewer.isEmpty { reviewer = s.reviewer }
        decision = s.decision
        if comment.isEmpty { comment = s.comment }
        if strokes.isEmpty { strokes = s.strokes }
    }
}

/// Finger signature pad — normalised strokes so they re-render at any size.
struct SignaturePad: View {
    @Binding var strokes: [[CGPointCodable]]
    @State private var current: [CGPointCodable] = []

    var body: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(Palette.bgSecondary)
                RoundedRectangle(cornerRadius: 14).stroke(Palette.border, lineWidth: 1)
                Rectangle().fill(Palette.border).frame(height: 1).padding(.horizontal, 20).offset(y: 36)

                Path { p in
                    for stroke in strokes { addStroke(stroke, to: &p, size: geo.size) }
                    addStroke(current, to: &p, size: geo.size)
                }
                .stroke(Palette.title, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        let pt = CGPointCodable(CGPoint(x: v.location.x / geo.size.width, y: v.location.y / geo.size.height))
                        current.append(pt)
                    }
                    .onEnded { _ in
                        if !current.isEmpty { strokes.append(current); current = [] }
                    }
            )
        }
    }
    private func addStroke(_ stroke: [CGPointCodable], to path: inout Path, size: CGSize) {
        guard let first = stroke.first else { return }
        path.move(to: CGPoint(x: first.x * Double(size.width), y: first.y * Double(size.height)))
        for pt in stroke.dropFirst() {
            path.addLine(to: CGPoint(x: pt.x * Double(size.width), y: pt.y * Double(size.height)))
        }
    }
}

// MARK: - Reports & Export (screen 19)

struct ReportsExportView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    @State private var sections = ReportSections()
    @State private var notes = ""
    @State private var showShare = false
    @State private var shareItems: [Any] = []
    @State private var showPreview = false
    @State private var toast: String?

    var body: some View {
        DetailScaffold(title: "Reports & Export") {
            BigHeader(title: "Build a clean local report or PDF.",
                      subtitle: "For yourself, the client and the buy.",
                      icon: "square.and.arrow.up", tint: Palette.secondary)

            if let wall = store.selectedWall {
                WallSelectorCard()

                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "checkmark.square", text: "Include Sections")
                    toggleRow("Coat system", $sections.coats)
                    toggleRow("Material per coat", $sections.material)
                    toggleRow("Mesh & beads", $sections.meshBeads)
                    toggleRow("Weather window", $sections.weather)
                    toggleRow("Cost estimate", $sections.cost)
                    toggleRow("Defects", $sections.defects)
                    toggleRow("Approval signoff", $sections.signoff)
                }
                .coatCard()

                VStack(alignment: .leading, spacing: 8) {
                    SectionTitle(icon: "note.text", text: "Notes")
                    LabeledField(title: "Report note", placeholder: "anything to add", text: $notes)
                }
                .coatCard()

                if showPreview {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionTitle(icon: "doc.plaintext", text: "Preview")
                        Text(ReportBuilder.text(for: wall, sections: sections, units: currentUnits()))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(Palette.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .coatCard()
                }

                Button(action: { withAnimation { showPreview.toggle() } }) {
                    Label(showPreview ? "Hide Report" : "Generate Report", systemImage: "doc.text.fill")
                }.buttonStyle(PrimaryButtonStyle())

                HStack(spacing: 12) {
                    Button(action: { exportPDF(wall) }) { Label("Export PDF", systemImage: "square.and.arrow.up") }
                        .buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))
                    Button(action: { shareText(wall) }) { Label("Share", systemImage: "square.and.arrow.up") }
                        .buttonStyle(SecondaryButtonStyle())
                }
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Label("Back to Walls", systemImage: "chevron.left")
                }.buttonStyle(SecondaryButtonStyle())
            } else {
                EmptyWallsCard()
            }
        }
        .bcToast($toast)
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
    }

    private func toggleRow(_ title: String, _ binding: Binding<Bool>) -> some View {
        Toggle(isOn: binding) {
            Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(Palette.textPrimary)
        }.toggleStyle(SwitchToggleStyle(tint: Palette.primary))
    }

    private func exportPDF(_ wall: Wall) {
        if let url = ReportBuilder.pdf(for: wall, sections: sections, units: currentUnits()) {
            shareItems = [url]; showShare = true
        } else { popToast($toast, "Couldn't build PDF") }
    }
    private func shareText(_ wall: Wall) {
        var text = ReportBuilder.text(for: wall, sections: sections, units: currentUnits())
        if !notes.isEmpty { text += "\nNotes: \(notes)\n" }
        shareItems = [text]; showShare = true
    }
}
