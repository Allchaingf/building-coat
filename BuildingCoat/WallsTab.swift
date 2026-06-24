//
//  WallsTab.swift
//  BuildingCoat
//
//  Walls list + Add Wall, Wall Detail, Area Capture, Photo Markup, Defects.
//

import SwiftUI

// MARK: - Hub

struct WallsTab: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    BigHeader(title: "Facade Walls",
                              subtitle: "Your local base of facade walls & systems.",
                              icon: "square.grid.2x2.fill")

                    summaryStrip

                    Button(action: { showAdd = true }) {
                        Label("New Wall Record", systemImage: "plus")
                    }
                    .buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))

                    if store.walls.isEmpty {
                        EmptyWallsCard()
                    } else {
                        ForEach(store.walls) { wall in
                            NavigationLink(destination: WallDetailView(wallID: wall.id)) {
                                WallRow(wall: wall)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }

                    Color.clear.frame(height: 92)
                }
                .padding(.horizontal, 18).padding(.top, 8)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationBarTitle("Walls", displayMode: .inline)
            .navigationBarItems(trailing: SettingsGearLink())
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear { BCNav.configure() }
        .sheet(isPresented: $showAdd) {
            AddWallView().environmentObject(store)
        }
    }

    private var summaryStrip: some View {
        HStack(spacing: 10) {
            StatPill(icon: "square.stack.3d.up.fill", value: "\(store.walls.count)", caption: "Walls", tint: Palette.primary)
            StatPill(icon: "exclamationmark.triangle.fill",
                     value: "\(store.walls.reduce(0) { $0 + $1.defects.count })", caption: "Defects", tint: Palette.defect)
            StatPill(icon: "checkmark.seal.fill",
                     value: "\(store.walls.filter { $0.status == .completed }.count)", caption: "Done", tint: Palette.ok)
        }
    }
}

struct WallRow: View {
    let wall: Wall
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14).fill(Palette.bgSecondary).frame(width: 58, height: 58)
                if let img = Image.fromData(wall.photoData) {
                    img.resizable().scaledToFill().frame(width: 58, height: 58)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                } else {
                    Image(systemName: wall.substrate.icon).font(.system(size: 22, weight: .bold)).foregroundColor(Palette.primary)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(wall.title).font(.system(size: 16, weight: .heavy)).foregroundColor(Palette.title).lineLimit(1)
                HStack(spacing: 6) {
                    Image(systemName: wall.status.icon).font(.system(size: 10, weight: .bold))
                    Text(wall.status.rawValue).font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(wall.status.color)
                Text("\(fmt(wall.netArea)) m² · \(wall.coats.count) coats · \(wall.totalBags) bags")
                    .font(.system(size: 12)).foregroundColor(Palette.textSecondary)
            }
            Spacer()
            VStack(spacing: 6) {
                ReadinessRing(value: wall.readiness, size: 40)
                Circle().fill(wall.priority.color).frame(width: 8, height: 8)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Palette.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))
        .shadow(color: Palette.shadow, radius: 8, y: 4)
    }
}

// MARK: - Add Wall

struct AddWallView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode

    @State private var title = ""
    @State private var substrate: Substrate = .brickBlock
    @State private var system: CoatSystemType = .three
    @State private var climate: ClimatePreset = .mild
    @State private var priority: Priority = .medium
    @State private var width: Double = 6
    @State private var height: Double = 3
    @State private var openings: Double = 2
    @State private var date = Date()

    var body: some View {
        NavigationView {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "square.and.pencil", text: "Wall")
                        LabeledField(title: "Project / Wall", placeholder: "e.g. North Facade", text: $title)
                        ChipPicker(title: "Substrate", options: Substrate.allCases, label: { $0.rawValue }, selection: $substrate)
                        ChipPicker(title: "Coat System", options: CoatSystemType.allCases, label: { $0.rawValue }, selection: $system)
                        ChipPicker(title: "Climate", options: ClimatePreset.allCases, label: { $0.rawValue }, selection: $climate)
                        ChipPicker(title: "Priority", options: Priority.allCases, label: { $0.rawValue }, selection: $priority)
                    }
                    .coatCard()

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "ruler.fill", text: "Quick Size (m)")
                        HStack(spacing: 12) {
                            NumberField(title: "Width", value: $width, suffix: "m")
                            NumberField(title: "Height", value: $height, suffix: "m")
                        }
                        NumberField(title: "Openings (windows/doors)", value: $openings, suffix: "m²")
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                            .font(.system(size: 14, weight: .semibold))
                            .accentColor(Palette.primary)
                        Text("Net area: \(fmt(max(0, width*height - openings))) m²")
                            .font(.system(size: 13, weight: .bold)).foregroundColor(Palette.primary)
                    }
                    .coatCard()

                    Button(action: create) {
                        Label("Create Wall Record", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle(fill: Palette.action, fg: Palette.onAction))
                    Color.clear.frame(height: 20)
                }
                .padding(.horizontal, 18).padding(.top, 10)
            }
            .background(Palette.bg.ignoresSafeArea())
            .navigationBarTitle("New Wall", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() })
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func create() {
        var w = store.newWall(title: title, substrate: substrate, system: system, climate: climate)
        w.priority = priority
        w.width = width; w.height = height; w.openingsArea = openings
        w.date = date
        store.addWall(w)
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Wall Detail (screen 16)

struct WallDetailView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) var presentationMode
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                content(wall)
            } else {
                Text("Wall not found").foregroundColor(Palette.textSecondary)
            }
        }
        .background(Palette.bg.ignoresSafeArea())
        .navigationBarTitle("Wall Detail", displayMode: .inline)
        .bcToast($toast)
    }

    private func content(_ wall: Binding<Wall>) -> some View {
        let w = wall.wrappedValue
        return ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                // hero card
                VStack(spacing: 14) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(w.title).font(.system(size: 20, weight: .heavy)).foregroundColor(Palette.title)
                            Text("\(w.substrate.rawValue) · \(w.systemType.rawValue)")
                                .font(.system(size: 12, weight: .semibold)).foregroundColor(Palette.textSecondary)
                        }
                        Spacer()
                        ReadinessRing(value: w.readiness, size: 60)
                    }
                    LayeredWallView(coats: w.coats, meshEnabled: w.meshEnabled).frame(height: 120)
                    HStack(spacing: 10) {
                        StatPill(icon: "ruler.fill", value: "\(fmt(w.netArea))", caption: "Net m²")
                        StatPill(icon: "shippingbox.fill", value: "\(w.totalBags)", caption: "Bags", tint: Palette.action)
                        StatPill(icon: "square.grid.3x3.fill", value: "\(fmt(w.meshArea))", caption: "Mesh m²", tint: Palette.secondary)
                    }
                }
                .coatCard()

                // status + priority
                VStack(alignment: .leading, spacing: 12) {
                    SectionTitle(icon: "flag.fill", text: "Status")
                    statusPicker(wall)
                    ChipPicker(title: "Priority", options: Priority.allCases, label: { $0.rawValue }, selection: wall.priority)
                }
                .coatCard()

                // notes
                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(icon: "note.text", text: "Notes")
                    TextEditor(text: wall.notes)
                        .frame(height: 90)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Palette.bgSecondary))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.border, lineWidth: 1))
                        .font(.system(size: 14))
                }
                .coatCard()

                // tools
                VStack(spacing: 10) {
                    ToolRow(icon: "ruler.fill", title: "Wall Area Capture", subtitle: "Dimensions & openings", tint: Palette.primary) {
                        WallAreaCaptureView(wallID: wallID)
                    }
                    ToolRow(icon: "photo.fill", title: "Wall Photo Markup", subtitle: "Mark problem zones", tint: Palette.secondary) {
                        WallPhotoMarkupView(wallID: wallID)
                    }
                    ToolRow(icon: "square.stack.3d.up.fill", title: "Coat System", subtitle: "Layers & thickness", tint: Palette.primary, hot: true) {
                        CoatSystemView(wallID: wallID)
                    }
                    ToolRow(icon: "exclamationmark.triangle.fill", title: "Defect & Crack Notes", subtitle: "\(w.defects.count) logged", tint: Palette.defect) {
                        DefectListView(wallID: wallID)
                    }
                    ToolRow(icon: "doc.text.fill", title: "Approval Signoff", subtitle: w.signoff == nil ? "Not signed" : "Signed", tint: Palette.ok) {
                        ApprovalSignoffView(wallID: wallID)
                    }
                }

                // actions
                HStack(spacing: 12) {
                    Button(action: {
                        store.duplicate(w); popToast($toast, "Wall duplicated")
                    }) {
                        Label("Duplicate", systemImage: "doc.on.doc.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    Button(action: {
                        store.delete(w); presentationMode.wrappedValue.dismiss()
                    }) {
                        Label("Delete", systemImage: "trash.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle(fill: Palette.defect, fg: .white))
                }
                Color.clear.frame(height: 30)
            }
            .padding(.horizontal, 18).padding(.top, 8)
        }
    }

    private func statusPicker(_ wall: Binding<Wall>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(WallStatus.allCases) { s in
                    let on = wall.wrappedValue.status == s
                    HStack(spacing: 5) {
                        Image(systemName: s.icon).font(.system(size: 11, weight: .bold))
                        Text(s.rawValue).font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(on ? .white : s.color)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 11).fill(on ? s.color : s.color.opacity(0.12)))
                    .onTapGesture {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { wall.wrappedValue.status = s }
                    }
                }
            }
        }
    }
}

// MARK: - Wall Area Capture (screen 01)

struct WallAreaCaptureView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Wall Area Capture") {
                    BigHeader(title: "Enter the facade area and openings.",
                              subtitle: "Net area drives mix, mesh and beads.", icon: "ruler.fill")

                    VStack(alignment: .leading, spacing: 14) {
                        SectionTitle(icon: "ruler", text: "Dimensions")
                        LabeledField(title: "Project / Wall", text: wall.title)
                        HStack(spacing: 12) {
                            NumberField(title: "Width (m)", value: wall.width, suffix: "m")
                            NumberField(title: "Height (m)", value: wall.height, suffix: "m")
                        }
                        NumberField(title: "Openings cut out", value: wall.openingsArea, suffix: "m²")
                        NumberField(title: "Tolerance / waste", value: wall.tolerancePct, suffix: "%")
                    }
                    .coatCard()

                    VStack(spacing: 10) {
                        areaRow("Gross area", wall.wrappedValue.grossArea, Palette.textSecondary)
                        Divider().background(Palette.divider)
                        areaRow("Openings", -wall.wrappedValue.openingsArea, Palette.defect)
                        Divider().background(Palette.divider)
                        areaRow("Net area", wall.wrappedValue.netArea, Palette.primary, bold: true)
                        areaRow("Order area (+\(trimNum(wall.wrappedValue.tolerancePct))%)", wall.wrappedValue.orderArea, Palette.action, bold: true)
                    }
                    .coatCard()

                    HStack(spacing: 12) {
                        Button(action: {
                            wall.wrappedValue.status = .prepping; popToast($toast, "Wall locked")
                        }) { Label("Lock Wall", systemImage: "lock.fill") }
                            .buttonStyle(PrimaryButtonStyle())
                        Button(action: { popToast($toast, "Measure kept") }) {
                            Label("Keep", systemImage: "tray.and.arrow.down.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                    }
                    HStack(spacing: 12) {
                        Button(action: {
                            wall.wrappedValue.width = 0; wall.wrappedValue.height = 0; wall.wrappedValue.openingsArea = 0
                            popToast($toast, "Fields cleared")
                        }) { Label("Clear Fields", systemImage: "xmark.circle") }
                            .buttonStyle(SecondaryButtonStyle())
                        NavigationLink(destination: CoatSystemView(wallID: wallID)) {
                            HStack { Text("Open Coat System"); Image(systemName: "arrow.right") }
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

    private func areaRow(_ t: String, _ v: Double, _ c: Color, bold: Bool = false) -> some View {
        HStack {
            Text(t).font(.system(size: 14, weight: bold ? .heavy : .semibold)).foregroundColor(Palette.textPrimary)
            Spacer()
            Text("\(fmt(v, 2)) m²").font(.system(size: 15, weight: .heavy)).foregroundColor(c)
        }
    }
}

// MARK: - Wall Photo Markup (screen 02)

struct WallPhotoMarkupView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var showPicker = false
    @State private var pickerSource: UIImagePickerController.SourceType = .photoLibrary
    @State private var newLabel = "Crack"
    @State private var newSeverity = 3
    @State private var toast: String?

    private let labels = ["Crack", "Plinth", "Reveal", "Projection", "Damp"]

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Photo Markup") {
                    BigHeader(title: "Photo the facade and mark problem zones.",
                              subtitle: "Tap the photo to drop a marker.", icon: "photo.fill", tint: Palette.secondary)

                    // photo canvas
                    GeometryReader { geo in
                        ZStack {
                            if let img = Image.fromData(wall.wrappedValue.photoData) {
                                img.resizable().scaledToFill()
                            } else {
                                ZStack {
                                    Palette.bgSecondary
                                    VStack(spacing: 8) {
                                        Image(systemName: "photo").font(.system(size: 34)).foregroundColor(Palette.textMuted)
                                        Text("No photo yet").font(.system(size: 13, weight: .semibold)).foregroundColor(Palette.textMuted)
                                    }
                                }
                            }
                            ForEach(wall.wrappedValue.markups) { m in
                                markerView(m).position(x: geo.size.width * CGFloat(m.x), y: geo.size.height * CGFloat(m.y))
                            }
                        }
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0).onEnded { v in
                                let loc = v.location
                                let m = Markup(label: newLabel, severity: newSeverity, caption: "",
                                               x: Double(loc.x / geo.size.width), y: Double(loc.y / geo.size.height))
                                wall.wrappedValue.markups.append(m)
                                popToast($toast, "Marker pinned")
                            }
                        )
                    }
                    .frame(height: 240)
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Palette.border, lineWidth: 1))

                    HStack(spacing: 12) {
                        Button(action: { pickerSource = .camera; showPicker = true }) {
                            Label("Camera", systemImage: "camera.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                        Button(action: { pickerSource = .photoLibrary; showPicker = true }) {
                            Label("Library", systemImage: "photo.on.rectangle")
                        }.buttonStyle(SecondaryButtonStyle())
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "mappin.and.ellipse", text: "Next Marker")
                        ChipPicker(title: "Mark Area", options: labels, label: { $0 }, selection: $newLabel)
                        severityPicker
                    }
                    .coatCard()

                    if !wall.wrappedValue.markups.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(icon: "list.bullet", text: "Markers")
                            ForEach(wall.wrappedValue.markups) { m in
                                HStack {
                                    Circle().fill(severityColor(m.severity)).frame(width: 10, height: 10)
                                    Text(m.label).font(.system(size: 14, weight: .bold)).foregroundColor(Palette.title)
                                    Spacer()
                                    Text("Sev \(m.severity)").font(.system(size: 12, weight: .bold)).foregroundColor(severityColor(m.severity))
                                    Button(action: { wall.wrappedValue.markups.removeAll { $0.id == m.id } }) {
                                        Image(systemName: "trash").foregroundColor(Palette.defect)
                                    }
                                }
                                .padding(10)
                                .background(RoundedRectangle(cornerRadius: 11).fill(Palette.bgSecondary))
                            }
                        }
                        .coatCard()
                    }
                }
                .bcToast($toast)
                .sheet(isPresented: $showPicker) {
                    ImagePicker(sourceType: pickerSource) { img in
                        wall.wrappedValue.photoData = img.compressedData()
                    }
                }
            } else { Text("Wall not found") }
        }
    }

    private var severityPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Severity").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { s in
                    Text("\(s)").font(.system(size: 15, weight: .heavy))
                        .foregroundColor(newSeverity == s ? .white : Palette.textSecondary)
                        .frame(width: 44, height: 40)
                        .background(RoundedRectangle(cornerRadius: 10).fill(newSeverity == s ? severityColor(s) : Palette.bgSecondary))
                        .onTapGesture { withAnimation { newSeverity = s } }
                }
            }
        }
    }

    private func markerView(_ m: Markup) -> some View {
        ZStack {
            Circle().fill(severityColor(m.severity)).frame(width: 26, height: 26)
            Circle().stroke(Color.white, lineWidth: 2).frame(width: 26, height: 26)
            Text("\(m.severity)").font(.system(size: 12, weight: .heavy)).foregroundColor(.white)
        }
        .shadow(color: .black.opacity(0.3), radius: 3)
    }

    private func severityColor(_ s: Int) -> Color {
        switch s { case 1,2: return Palette.ok; case 3: return Palette.warn; default: return Palette.defect }
    }
}

// MARK: - Defect & Crack Notes (screen 15)

struct DefectListView: View {
    let wallID: UUID
    @EnvironmentObject var store: AppStore
    @State private var type: DefectType = .crack
    @State private var severity = 3
    @State private var fix = ""
    @State private var caption = ""
    @State private var photoData: Data?
    @State private var showPicker = false
    @State private var toast: String?

    var body: some View {
        Group {
            if let wall = store.binding(for: wallID) {
                DetailScaffold(title: "Defects") {
                    BigHeader(title: "Log cracks, debonding and efflorescence.",
                              subtitle: "Defects feed the report & signoff.", icon: "exclamationmark.triangle.fill", tint: Palette.defect)

                    VStack(alignment: .leading, spacing: 12) {
                        SectionTitle(icon: "plus.circle.fill", text: "New Defect", tint: Palette.defect)
                        ChipPicker(title: "Defect Type", options: DefectType.allCases, label: { $0.rawValue }, selection: $type)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Severity \(severity)").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.textSecondary)
                            Slider(value: Binding(get: { Double(severity) }, set: { severity = Int($0) }), in: 1...5, step: 1)
                                .accentColor(Palette.defect)
                        }
                        LabeledField(title: "Fix Action", placeholder: "e.g. stitch with mesh", text: $fix)
                        LabeledField(title: "Caption", placeholder: "where / detail", text: $caption)
                        if let img = Image.fromData(photoData) {
                            img.resizable().scaledToFill().frame(height: 120).clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        Button(action: { showPicker = true }) {
                            Label(photoData == nil ? "Add Photo" : "Replace Photo", systemImage: "camera.fill")
                        }.buttonStyle(SecondaryButtonStyle())
                        Button(action: { addDefect(wall) }) {
                            Label("Pin Defect", systemImage: "mappin.circle.fill")
                        }.buttonStyle(PrimaryButtonStyle(fill: Palette.defect, fg: .white))
                    }
                    .coatCard()

                    if wall.wrappedValue.defects.isEmpty {
                        Text("No defects logged.").font(.system(size: 13)).foregroundColor(Palette.textMuted)
                    } else {
                        ForEach(wall.wrappedValue.defects) { d in
                            defectCard(d, wall)
                        }
                    }
                }
                .bcToast($toast)
                .sheet(isPresented: $showPicker) {
                    ImagePicker(sourceType: .photoLibrary) { img in photoData = img.compressedData() }
                }
            } else { Text("Wall not found") }
        }
    }

    private func addDefect(_ wall: Binding<Wall>) {
        let d = DefectNote(type: type, severity: severity, fixAction: fix, caption: caption, photoData: photoData)
        wall.wrappedValue.defects.insert(d, at: 0)
        if severity >= 4 { wall.wrappedValue.status = .defect }
        fix = ""; caption = ""; photoData = nil
        popToast($toast, "Defect pinned")
    }

    private func defectCard(_ d: DefectNote, _ wall: Binding<Wall>) -> some View {
        HStack(spacing: 12) {
            if let img = Image.fromData(d.photoData) {
                img.resizable().scaledToFill().frame(width: 52, height: 52).clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Palette.defect.opacity(0.14)).frame(width: 52, height: 52)
                    Image(systemName: "exclamationmark.triangle.fill").foregroundColor(Palette.defect)
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(d.type.rawValue).font(.system(size: 15, weight: .bold)).foregroundColor(Palette.title)
                if !d.caption.isEmpty { Text(d.caption).font(.system(size: 12)).foregroundColor(Palette.textSecondary) }
                if !d.fixAction.isEmpty { Text("Fix: \(d.fixAction)").font(.system(size: 11, weight: .semibold)).foregroundColor(Palette.primary) }
            }
            Spacer()
            VStack(spacing: 6) {
                Text("S\(d.severity)").font(.system(size: 13, weight: .heavy)).foregroundColor(.white)
                    .padding(6).background(Circle().fill(d.severity >= 4 ? Palette.defect : Palette.warn))
                Button(action: { wall.wrappedValue.defects.removeAll { $0.id == d.id } }) {
                    Image(systemName: "trash").font(.system(size: 13)).foregroundColor(Palette.defect)
                }
            }
        }
        .coatCard(padding: 12)
    }
}
