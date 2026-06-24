//
//  AppStore.swift
//  BuildingCoat
//
//  Single source of truth. Persists to UserDefaults as JSON. No account, all local.
//

import SwiftUI
import Combine

final class AppStore: ObservableObject {
    @Published var walls: [Wall] = [] { didSet { save() } }
    @Published var reminders: [ReminderItem] = [] { didSet { saveReminders() } }
    @Published var selectedWallID: UUID?

    private let wallsKey = "bc_walls_v1"
    private let remindersKey = "bc_reminders_v1"

    init() {
        load()
        if selectedWallID == nil { selectedWallID = walls.first?.id }
    }

    // MARK: selection

    var selectedWall: Wall? {
        guard let id = selectedWallID else { return walls.first }
        return walls.first(where: { $0.id == id }) ?? walls.first
    }

    /// Binding to mutate the currently selected wall in place.
    func bindingForSelected() -> Binding<Wall>? {
        guard let wall = selectedWall, let idx = walls.firstIndex(where: { $0.id == wall.id }) else { return nil }
        return Binding(
            get: { self.walls[idx] },
            set: { self.walls[idx] = $0 }
        )
    }

    func binding(for id: UUID) -> Binding<Wall>? {
        guard let idx = walls.firstIndex(where: { $0.id == id }) else { return nil }
        return Binding(get: { self.walls[idx] }, set: { self.walls[idx] = $0 })
    }

    // MARK: CRUD

    func addWall(_ wall: Wall) {
        walls.insert(wall, at: 0)
        selectedWallID = wall.id
    }

    func update(_ wall: Wall) {
        if let idx = walls.firstIndex(where: { $0.id == wall.id }) { walls[idx] = wall }
    }

    func delete(_ wall: Wall) {
        walls.removeAll { $0.id == wall.id }
        if selectedWallID == wall.id { selectedWallID = walls.first?.id }
    }

    func deleteWall(at offsets: IndexSet) {
        let ids = offsets.map { walls[$0].id }
        walls.remove(atOffsets: offsets)
        if let sel = selectedWallID, ids.contains(sel) { selectedWallID = walls.first?.id }
    }

    @discardableResult
    func duplicate(_ wall: Wall) -> Wall {
        var copy = wall
        copy.id = UUID()
        copy.title = wall.title + " (copy)"
        copy.date = Date()
        copy.signoff = nil
        copy.coats = wall.coats.map { c in
            var nc = c; nc.id = UUID(); nc.cureStartedAt = nil; return nc
        }
        walls.insert(copy, at: 0)
        selectedWallID = copy.id
        return copy
    }

    // MARK: reminders

    func addReminder(_ r: ReminderItem) {
        reminders.insert(r, at: 0)
        NotificationManager.shared.schedule(r)
    }
    func removeReminder(_ r: ReminderItem) {
        reminders.removeAll { $0.id == r.id }
        NotificationManager.shared.cancel(id: r.notificationID)
    }
    func removeReminders(at offsets: IndexSet) {
        offsets.map { reminders[$0] }.forEach { NotificationManager.shared.cancel(id: $0.notificationID) }
        reminders.remove(atOffsets: offsets)
    }

    // MARK: persistence

    private func save() {
        if let data = try? JSONEncoder().encode(walls) {
            UserDefaults.standard.set(data, forKey: wallsKey)
        }
    }
    private func saveReminders() {
        if let data = try? JSONEncoder().encode(reminders) {
            UserDefaults.standard.set(data, forKey: remindersKey)
        }
    }
    private func load() {
        if let d = UserDefaults.standard.data(forKey: wallsKey),
           let arr = try? JSONDecoder().decode([Wall].self, from: d) {
            walls = arr
        }
        if let d = UserDefaults.standard.data(forKey: remindersKey),
           let arr = try? JSONDecoder().decode([ReminderItem].self, from: d) {
            reminders = arr
        }
    }

    func eraseAll() {
        walls = []
        reminders.forEach { NotificationManager.shared.cancel(id: $0.notificationID) }
        reminders = []
        selectedWallID = nil
    }

    // MARK: factories

    static func defaultCoats(for type: CoatSystemType) -> [Coat] {
        switch type {
        case .two:
            return [Coat(kind: .base, order: 1), Coat(kind: .top, order: 2)]
        case .three:
            return [Coat(kind: .scratch, order: 1), Coat(kind: .base, order: 2), Coat(kind: .top, order: 3)]
        case .thin:
            var c = Coat(kind: .base, order: 1); c.thicknessMM = 6; c.hasMesh = true
            return [c, Coat(kind: .top, order: 2)]
        }
    }

    func newWall(title: String, substrate: Substrate = .brickBlock,
                 system: CoatSystemType = .three, climate: ClimatePreset = .mild) -> Wall {
        var w = Wall(title: title.isEmpty ? "New Wall" : title)
        w.substrate = substrate
        w.systemType = system
        w.climate = climate
        w.coats = AppStore.defaultCoats(for: system)
        w.cost.currency = UserDefaults.standard.string(forKey: "bc_currency") ?? "USD"
        return w
    }

    func makeSampleWall() -> Wall {
        var w = Wall(title: "South Facade — Sample")
        w.substrate = .brickBlock
        w.systemType = .three
        w.width = 8.4; w.height = 5.6; w.openingsArea = 6.2; w.tolerancePct = 7
        w.priority = .high
        w.status = .rendering
        w.coats = AppStore.defaultCoats(for: .three)
        w.coats[0].cureStartedAt = Date().addingTimeInterval(-26 * 3600) // scratch cured
        w.meshEnabled = true; w.meshOverlapCM = 10; w.cornerPatches = 6; w.crackZones = 2
        w.climate = .mild
        w.weather = WeatherReading(tempC: 19, humidity: 58, rainRiskPct: 15, sunWind: .directSun)
        w.beads = BeadSpec(cornerBeadsM: 22, stopBeadsM: 14, bellcastM: 8.4, note: "Galvanised, plus PVC stop at reveals")
        w.prep = PrepSpec(cleaned: true, primed: true, dampened: true, repaired: false)
        w.finish = FinishSpec(texture: .roughcast, grainMM: 2.5, colorName: "Sand Beige", tool: "Spray hopper")
        w.access = AccessSpec(type: .tower, liftHeight: 5.6, reachZones: 3, safetyChecked: true)
        w.defects = [
            DefectNote(type: .crack, severity: 3, fixAction: "Stitch with mesh patch", caption: "Hairline over lintel"),
        ]
        return w
    }

    func loadSample() {
        let s = makeSampleWall()
        addWall(s)
    }
}
