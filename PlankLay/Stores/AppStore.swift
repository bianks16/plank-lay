import SwiftUI

final class AppStore: ObservableObject {
    @Published private(set) var data: AppData

    private let persistence = PersistenceManager.shared
    private let photos = PhotoStore.shared
    private let notifications = NotificationManager.shared

    init() {
        self.data = persistence.load()
    }

    // MARK: - Persistence

    func save() { persistence.save(data); objectWillChange.send() }
    func flush() { persistence.flush(data) }
    func exportData() -> Data? { persistence.exportData(data) }

    // MARK: - Onboarding

    func setupFromOnboarding(floorType: FloorType,
                             subfloor: Subfloor,
                             direction: InstallDirection,
                             plankLengthMM: Double,
                             plankWidthMM: Double) {
        data.defaultFloorType = floorType
        data.defaultSubfloor = subfloor
        data.defaultDirection = direction
        data.defaultPlankLengthMM = plankLengthMM
        data.defaultPlankWidthMM = plankWidthMM
        data.hasSeeded = true
        save()
    }

    /// A new room pre-filled from the onboarding defaults.
    func makeDefaultRoom(name: String) -> RoomProject {
        var r = RoomProject(name: name)
        r.floorType = data.defaultFloorType
        r.subfloor = data.defaultSubfloor
        r.direction = data.defaultDirection
        r.plankLengthMM = data.defaultPlankLengthMM
        r.plankWidthMM = data.defaultPlankWidthMM
        let preset = Presets.nearest(length: r.plankLengthMM, width: r.plankWidthMM)
        r.packAreaM2 = preset.packAreaM2
        r.planksPerPack = preset.planksPerPack
        return r
    }

    // MARK: - Rooms

    var rooms: [RoomProject] {
        data.rooms.sorted { $0.createdAt > $1.createdAt }
    }

    func room(_ id: UUID?) -> RoomProject? {
        guard let id = id else { return nil }
        return data.rooms.first { $0.id == id }
    }

    func addRoom(_ room: RoomProject) {
        data.rooms.append(room)
        log(.roomAdded, "Added room \(room.name)", roomName: room.name)
        save()
    }

    /// Silent upsert used by live editing bindings (no history spam).
    func updateRoom(_ room: RoomProject) {
        if let i = data.rooms.firstIndex(where: { $0.id == room.id }) {
            data.rooms[i] = room
        } else {
            data.rooms.append(room)
        }
        save()
    }

    func deleteRoom(_ room: RoomProject) {
        // clean up photos
        for p in room.photos { photos.delete(p.imageID) }
        for d in room.defects { if let id = d.imageID { photos.delete(id) } }
        notifications.cancelAcclimation(roomID: room.id)
        data.rooms.removeAll { $0.id == room.id }
        save()
    }

    func roomBinding(_ id: UUID) -> Binding<RoomProject> {
        Binding(
            get: { self.data.rooms.first(where: { $0.id == id }) ?? RoomProject(name: "Room") },
            set: { self.updateRoom($0) }
        )
    }

    func setStatus(_ roomID: UUID, _ status: RoomStatus) {
        guard var r = room(roomID) else { return }
        let was = r.status
        r.status = status
        updateRoom(r)
        if was != status {
            switch status {
            case .inProgress: log(.laidOut, "\(r.name) — laying started", roomName: r.name)
            case .done: log(.floorFinished, "\(r.name) — floor finished", roomName: r.name)
            case .issue: log(.defectLogged, "\(r.name) — marked with an issue", roomName: r.name)
            default: break
            }
        }
    }

    // MARK: - Obstacles

    func addObstacle(to roomID: UUID, _ obstacle: Obstacle) {
        guard var r = room(roomID) else { return }
        r.obstacles.append(obstacle)
        updateRoom(r)
    }
    func removeObstacle(from roomID: UUID, _ obstacle: Obstacle) {
        guard var r = room(roomID) else { return }
        r.obstacles.removeAll { $0.id == obstacle.id }
        updateRoom(r)
    }

    // MARK: - Photos

    func addPhoto(to roomID: UUID, stage: PhotoStage, image: UIImage, note: String = "") {
        guard var r = room(roomID) else { return }
        let imageID = photos.save(image)
        r.photos.append(PhotoItem(stage: stage, imageID: imageID, note: note))
        updateRoom(r)
        log(.photoAdded, "\(r.name) — \(stage.label) photo", roomName: r.name)
        if stage == .underlay { log(.underlayDone, "\(r.name) — underlay laid", roomName: r.name) }
    }
    func removePhoto(from roomID: UUID, _ photo: PhotoItem) {
        guard var r = room(roomID) else { return }
        photos.delete(photo.imageID)
        r.photos.removeAll { $0.id == photo.id }
        updateRoom(r)
    }

    // MARK: - Defects

    func addDefect(to roomID: UUID, _ defect: Defect, image: UIImage?) {
        guard var r = room(roomID) else { return }
        var d = defect
        if let img = image { d.imageID = photos.save(img) }
        r.defects.append(d)
        if r.status != .done { r.status = .issue }
        updateRoom(r)
        log(.defectLogged, "\(r.name) — \(d.kind.label)", roomName: r.name)
    }
    func removeDefect(from roomID: UUID, _ defect: Defect) {
        guard var r = room(roomID) else { return }
        if let id = defect.imageID { photos.delete(id) }
        r.defects.removeAll { $0.id == defect.id }
        updateRoom(r)
    }

    var allDefects: [(room: RoomProject, defect: Defect)] {
        data.rooms.flatMap { room in room.defects.map { (room, $0) } }
            .sorted { $0.defect.date > $1.defect.date }
    }

    // MARK: - Acclimation

    func startAcclimation(roomID: UUID) {
        guard var r = room(roomID) else { return }
        r.acclimationStart = Date()
        updateRoom(r)
        if let done = r.acclimationDoneDate {
            notifications.scheduleAcclimation(roomID: r.id, roomName: r.name, fireDate: done)
            log(.reminderSet, "\(r.name) — acclimation timer set", roomName: r.name)
        }
    }

    // MARK: - Reminders

    var reminders: [ReminderItem] {
        data.reminders.sorted { $0.fireDate < $1.fireDate }
    }

    func addReminder(_ reminder: ReminderItem) {
        data.reminders.append(reminder)
        notifications.schedule(reminder)
        log(.reminderSet, "Reminder: \(reminder.title.isEmpty ? reminder.kind.label : reminder.title)")
        save()
    }
    func updateReminder(_ reminder: ReminderItem) {
        if let i = data.reminders.firstIndex(where: { $0.id == reminder.id }) {
            data.reminders[i] = reminder
        }
        notifications.schedule(reminder)
        save()
    }
    func toggleReminder(_ reminder: ReminderItem, on: Bool) {
        guard var r = data.reminders.first(where: { $0.id == reminder.id }) else { return }
        r.isEnabled = on
        if on { notifications.schedule(r) } else { notifications.cancel(r) }
        updateReminder(r)
    }
    func deleteReminder(_ reminder: ReminderItem) {
        notifications.cancel(reminder)
        data.reminders.removeAll { $0.id == reminder.id }
        save()
    }

    // MARK: - Cost

    var costBook: CostBook { data.costBook }
    func updateCostBook(_ book: CostBook) { data.costBook = book; save() }

    // MARK: - History

    var history: [HistoryEvent] { data.history.sorted { $0.date > $1.date } }

    func log(_ kind: HistoryKind, _ text: String, roomName: String? = nil) {
        data.history.append(HistoryEvent(kind: kind, text: text, roomName: roomName))
        if data.history.count > 200 { data.history.removeFirst(data.history.count - 200) }
        save()
    }
    func clearHistory() { data.history.removeAll(); save() }

    // MARK: - Project totals

    var totalAreaM2: Double { data.rooms.reduce(0) { $0 + $1.floorAreaM2 } }
    var totalPacks: Int { data.rooms.reduce(0) { $0 + $1.layout.packsNeeded } }
    func totalCost() -> Double { data.rooms.reduce(0) { $0 + $1.estimate(costBook: data.costBook).grandTotal } }

    var attentionRoomCount: Int {
        data.rooms.filter { $0.layout.lastRowIsNarrow || $0.status == .issue }.count
    }

    // MARK: - Demo / reset

    func addDemoRoom() { addRoom(SampleData.demoRoom()) }

    func resetAll() {
        for r in data.rooms {
            for p in r.photos { photos.delete(p.imageID) }
            for d in r.defects { if let id = d.imageID { photos.delete(id) } }
            notifications.cancelAcclimation(roomID: r.id)
        }
        for rem in data.reminders { notifications.cancel(rem) }
        data = AppData()
        data.hasSeeded = true
        save()
    }
}
