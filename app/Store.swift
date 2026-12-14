import CoreLocation
import Foundation
import SwiftUI

/// What the person has pointed at. Every card and the inspector read the same pick.
enum Pick: Equatable {
    case graha(String)
    case sign(Int)
    /// a Vimshottari period by its lords from mahadasha down, with its span
    case period(lords: [String], start: Double, end: Double)

    /// the graha this pick speaks of, if any
    var graha: String? {
        switch self {
        case .graha(let code): return code
        case .period(let lords, _, _): return lords.last
        case .sign: return nil
        }
    }
}

/// Runs engine readings off the main thread, one at a time; while one runs only the newest request waits.
@MainActor
final class Feed {
    private let queue = DispatchQueue(label: "form-jyotish.engine", qos: .userInitiated)
    private var busy = false
    private var waiting: (work: () -> Result<Chart, Error>, done: (Result<Chart, Error>) -> Void)?

    func submit(_ work: @escaping () -> Result<Chart, Error>, done: @escaping (Result<Chart, Error>) -> Void) {
        if busy { waiting = (work, done); return }
        busy = true
        queue.async {
            let result = work()
            DispatchQueue.main.async {
                done(result)
                self.busy = false
                if let next = self.waiting { self.waiting = nil; self.submit(next.work, done: next.done) }
            }
        }
    }
}

/// What the pointer rests on, and what a yoga or the walk-through lights up. Kept apart from the store so that a
/// move of the pointer redraws the charts, rows and explanation that show it, and nothing else.
@MainActor
final class Pointer: ObservableObject {
    static let shared = Pointer()
    @Published var hover: Pick?
    @Published var glow: [String] = []
}

/// The saved births, the chart on the desk, the moment under view, and what is picked.
@MainActor
final class Store: ObservableObject {
    nonisolated static let workspaces = ["Guide", "Strength", "Overview", "Yogas", "Dasha", "Transits", "Vargas", "Reading", "Annual", "Match"]
    /// the desks whose methods Light on Life does not teach: they stand last, as additions
    nonisolated static let additions: Set<String> = ["Annual", "Match"]
    /// Cards that belong together stand next to each other: the workspace lays neighbours side by side
    /// where the window has room, so a chart sits beside the table that reads it.
    static let standardLayout: [String: [String]] = [
        "Guide": ["guide", "chart:0", "zodiac", "graha-meanings", "bhava-classes", "bhava-karakas", "bhava-meanings", "rashi-elements", "rashi-meanings", "nakshatras", "anatomy", "lagna-vichara", "bhava-vichara", "houses", "reading", "glossary", "sources"],
        "Reading": ["proforma-a", "proforma-rahu-ketu", "atma-amatya", "ishta-reading", "karakas", "arudhas"],
        "Match": ["match", "chart:0", "moon"],
        "Annual": ["annual", "chart:0", "dasha-context"],
        "Overview": ["chart:0", "transit-chart", "chart:5", "moon", "grahas", "panchanga", "edges", "birth", "timeline"],
        "Vargas": (0..<16).map { "chart:\($0)" },
        "Dasha": ["chart:0", "transit-chart", "dasha-context", "dasha-sequence", "timeline", "dashas", "dasha-lords", "events", "other-dashas"],
        "Strength": ["bala-sky", "bala-table", "bala-keys", "bala-navamsa", "bala-relations", "bala-charts", "chart:0", "avasthas", "shadbala", "ashtakavarga"],
        "Yogas": ["chart:0", "yogas", "nabhasa", "aspects"],
        "Transits": ["chart:0", "transit-chart", "gochara", "shani", "dina", "transits", "transit-dates", "timeline"],
    ]
    /// the desk's arrangement was redrawn at this number; an earlier saved arrangement gives way to it once
    static let layoutVersion = 4

    @Published var births: [Birth] = [] { didSet { save(); if births.first(where: { $0.id == current }) != oldValue.first(where: { $0.id == current }) { readNatal() } } }
    @Published var current: Birth.ID? { didSet { if current != oldValue { moment = nil; rectify = 0; pick = nil; chart = nil; readNatal() } } }
    /// the birth chart, with any unapplied rectification
    @Published var chart: Chart?
    /// the sky at `moment`; nil while the desk stands at the birth
    @Published var sky: Chart?
    /// the moment under view; nil means the birth itself
    @Published var moment: Date? { didSet { readSky() } }
    /// where a later sky is read from; nil reads it from the birth place
    struct Here: Codable, Equatable { var place: String; var latitude: Double; var longitude: Double; var zone: String }
    @Published var here: Here? = Store.trial ? nil : UserDefaults.standard.data(forKey: "here").flatMap { try? JSONDecoder().decode(Here.self, from: $0) } {
        didSet { if !Store.trial { defaults.set(here.flatMap { try? JSONEncoder().encode($0) }, forKey: "here") }; readSky() }
    }
    var skyZone: TimeZone { here.flatMap { TimeZone(identifier: $0.zone) } ?? zone }
    var skyPlace: String { here?.place ?? birth.flatMap { $0.place.isEmpty ? nil : $0.place } ?? "the birth place" }
    /// seconds added to the birth time while rectifying, not yet written to the birth
    @Published var rectify: Double = 0 { didSet { if rectify != oldValue { readNatal() } } }
    @Published var rectifying = false
    @Published var pick: Pick?
    /// what the pointer rests on. It lives in `Pointer`, not here: a change in the store redraws every card on the
    /// desk, and the pointer moves far too often for that. Only views that light up under the pointer watch it.
    var hover: Pick? { get { Pointer.shared.hover } set { if Pointer.shared.hover != newValue { Pointer.shared.hover = newValue } } }
    /// the step of the walk-through that is open; nil when it is closed
    @Published var tourAt: Int? = nil
    /// guidance for a reader who knows the tradition: each card states its method in place of the plain words
    /// whether the desks and cards that stand outside the textbook are shown
    @Published var showAdditions: Bool = UserDefaults.standard.object(forKey: "showAdditions") as? Bool ?? false {
        didSet { if !Store.trial { defaults.set(showAdditions, forKey: "showAdditions") }; if !showAdditions, Store.additions.contains(workspace) { workspace = "Guide" } }
    }
    @Published var familiar: Bool = UserDefaults.standard.bool(forKey: "familiar") { didSet { if !Store.trial { defaults.set(familiar, forKey: "familiar") } } }
    /// the guidance level as one choice: learning, familiar, off
    var guidance: String {
        get { !showHelp ? "off" : familiar ? "familiar" : "learning" }
        set { if showHelp != (newValue != "off") { showHelp = newValue != "off" }; if newValue != "off", familiar != (newValue == "familiar") { familiar = newValue == "familiar" } }
    }
    /// grahas lit together on every card while the pointer rests on something they form: a yoga, a period
    var glow: [String] { get { Pointer.shared.glow } set { if Pointer.shared.glow != newValue { Pointer.shared.glow = newValue } } }
    /// whether the inspector shows what the pointer rests on, or only what was clicked
    /// the explanation column at the right: whether it shows, and how wide it stands
    static let inspectorNarrowest = 150.0, inspectorStandard = 210.0, inspectorWidest = 480.0
    @Published var inspectorShown: Bool = UserDefaults.standard.object(forKey: "inspectorShown") as? Bool ?? true { didSet { if !Store.trial { defaults.set(inspectorShown, forKey: "inspectorShown") } } }
    @Published var inspectorWidth: Double = UserDefaults.standard.object(forKey: "inspectorWidth") as? Double ?? Store.inspectorStandard { didSet { if !Store.trial { defaults.set(inspectorWidth, forKey: "inspectorWidth") } } }
    @Published var followPointer: Bool = UserDefaults.standard.object(forKey: "followPointer") as? Bool ?? true { didSet { defaults.set(followPointer, forKey: "followPointer") } }
    /// what the inspector and the charts speak of: the thing under the pointer, else the thing clicked
    var focus: Pick? { followPointer ? (hover ?? pick) : pick }
    @Published var problem: String?
    /// the type-to-do-anything panel is open
    @Published var paletteShown = false
    /// what is typed into the glossary's search
    @Published var glossary = ""
    /// charts drawn large, a row to themselves: the birth chart is, until told otherwise
    @Published var enlarged: Set<String> = {
        // the Rasi chart is at its largest by default; that default is laid over an earlier saved choice once
        let defaults = UserDefaults.standard
        var saved = Set(defaults.stringArray(forKey: "enlarged") ?? ["chart:0", "transit-chart"])
        if !defaults.bool(forKey: "rasiLargeByDefault") { saved.insert("chart:0"); defaults.set(true, forKey: "rasiLargeByDefault"); defaults.set(Array(saved), forKey: "enlarged") }
        // the transit chart stands beside the Rasi chart at the same size: it takes the Rasi chart's size once
        if !defaults.bool(forKey: "transitSizedWithRasi") { if saved.contains("chart:0") { saved.insert("transit-chart") }; defaults.set(true, forKey: "transitSizedWithRasi"); defaults.set(Array(saved), forKey: "enlarged") }
        return saved
    }() { didSet { defaults.set(Array(enlarged), forKey: "enlarged") } }
    func toggleEnlarged(_ id: String) { if enlarged.contains(id) { enlarged.remove(id) } else { enlarged.insert(id) } }
    /// what the palette opens with typed in: used by the palette's click witness
    var paletteSeed = ""
    /// a word asked about from the command palette: explained in the inspector, wherever the desk stands
    @Published var lookedUp: String? = nil { didSet { if let lookedUp { explanation = Lore.explain(term: lookedUp, chart: chart) } } }
    /// what a clicked fact means: shown on a card over the desk until closed
    @Published var explanation: Explanation? = nil { didSet { if explanation == nil, lookedUp != nil { lookedUp = nil } } }
    /// a card the workspace is asked to bring into view
    @Published var showCard: String? = nil
    @Published var workspace: String { didSet { if !Store.trial { defaults.set(workspace, forKey: "workspace") } } }
    @Published var layout: [String: [String]] { didSet { if !Store.trial { defaults.set(try? JSONEncoder().encode(layout), forKey: "layout") } } }
    /// a run that only pictures or probes the window: it shows the standard desk and writes nothing of the desk's
    /// arrangement, workspace or guidance level
    /// `--scroll 900` draws the desk that many points further down: a picture of what stands below the window's edge
    static let probeScroll: CGFloat = CommandLine.arguments.firstIndex(of: "--scroll").flatMap { CommandLine.arguments.count > $0 + 1 ? Double(CommandLine.arguments[$0 + 1]) : nil }.map { CGFloat($0) } ?? 0
    static let trial = ["--snapshot", "--probe-tour", "--probe-table", "--probe-tabs", "--probe-palette", "--probe-speed"].contains { CommandLine.arguments.contains($0) }
    /// how large the desk is drawn: 1 is the system's own text size
    @Published var textScale: Double = UserDefaults.standard.object(forKey: "textScale") as? Double ?? 1.15 { didSet { defaults.set(textScale, forKey: "textScale") } }
    static let textScales: [(name: String, scale: Double)] = [("Small", 0.9), ("Standard", 1.0), ("Large", 1.15), ("Larger", 1.3), ("Largest", 1.5)]
    /// The node and the ayanamsa belong to the chart on the desk: choosing one writes it into that chart, and
    /// each chart comes up with its own. A chart that has never been given one follows the app's default.
    @Published var node: String { didSet { if node != oldValue { keep(\.node, node, key: "node"); readNatal(); readSky() } } }
    @Published var ayanamsa: String { didSet { if ayanamsa != oldValue { keep(\.ayanamsa, ayanamsa, key: "ayanamsa"); readNatal(); readSky() } } }
    private var applying = false
    private func keep(_ path: WritableKeyPath<Birth, String?>, _ value: String, key: String) {
        guard !applying else { return }
        if let index { births[index][keyPath: path] = value } else { defaults.set(value, forKey: key) }
    }
    /// bring the chart's own settings to the desk
    private func applySettings() {
        guard let birth else { return }
        applying = true
        let wantNode = birth.node ?? defaults.string(forKey: "node") ?? "mean", wantAyanamsa = birth.ayanamsa ?? defaults.string(forKey: "ayanamsa") ?? "lahiri"
        if node != wantNode { node = wantNode }
        if ayanamsa != wantAyanamsa { ayanamsa = wantAyanamsa }
        applying = false
    }
    /// whether the Rasi and Transit charts write each graha's minutes of arc after its degree
    @Published var chartMinutes: Bool = UserDefaults.standard.object(forKey: "chartMinutes") as? Bool ?? true { didSet { defaults.set(chartMinutes, forKey: "chartMinutes") } }
    @Published var style: ChartStyle { didSet { defaults.set(style.rawValue, forKey: "style") } }
    /// explanations shown in place on every card and in the inspector; on until the person turns it off
    @Published var showHelp: Bool { didSet { if !Store.trial { defaults.set(showHelp, forKey: "showHelp") } } }

    private let defaults = UserDefaults.standard
    private let file: URL
    private let natalFeed = Feed(), skyFeed = Feed()

    init() {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("FormJyotish")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        file = folder.appendingPathComponent("charts.json")
        // A run that did not end cleanly (a force quit, a window that stopped answering) opens on the Guide,
        // so no page can hold the app closed to its own update.
        let endedCleanly = !defaults.bool(forKey: "running")
        workspace = endedCleanly ? defaults.string(forKey: "workspace").flatMap { Store.workspaces.contains($0) ? $0 : nil } ?? "Guide" : "Guide"
        defaults.set(true, forKey: "running")
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { _ in UserDefaults.standard.set(false, forKey: "running") }
        if !Store.trial, defaults.integer(forKey: "layoutVersion") < Store.layoutVersion { defaults.removeObject(forKey: "layout"); defaults.removeObject(forKey: "offeredCards"); defaults.set(Store.layoutVersion, forKey: "layoutVersion") }
        var saved = (Store.trial ? nil : defaults.data(forKey: "layout")).flatMap { try? JSONDecoder().decode([String: [String]].self, from: $0) } ?? Store.standardLayout
        // A saved layout gains each card that has since joined a workspace's standard set, once: the cards
        // already offered are remembered, so a card the person removed stays removed.
        let standard = Store.standardLayout.flatMap { name, cards in cards.map { name + "/" + $0 } }
        let offered = Set(defaults.stringArray(forKey: "offeredCards") ?? (defaults.data(forKey: "layout") == nil ? standard : []))
        for (name, cards) in Store.standardLayout {
            for (place, card) in cards.enumerated() where !offered.contains(name + "/" + card) && !(saved[name] ?? cards).contains(card) {
                var list = saved[name] ?? cards
                let before = cards[..<place].last { list.contains($0) }
                list.insert(card, at: before.flatMap { list.firstIndex(of: $0) }.map { $0 + 1 } ?? 0)
                saved[name] = list
            }
        }
        // cards that joined after an older copy of the app could still write its layout over the new one: each is
        // placed once more, by a flag of its own
        for (name, card, after) in [("Dasha", "dasha-sequence", "dasha-context"), ("Reading", "atma-amatya", "proforma-rahu-ketu"), ("Reading", "ishta-reading", "atma-amatya"), ("Reading", "karakas", "ishta-reading"), ("Reading", "arudhas", "karakas"), ("Yogas", "nabhasa", "yogas"), ("Dasha", "dasha-lords", "dashas")] where !defaults.bool(forKey: "placed-" + card) {
            var list = saved[name] ?? Store.standardLayout[name] ?? []
            if !list.contains(card) { list.insert(card, at: list.firstIndex(of: after).map { $0 + 1 } ?? list.count); saved[name] = list }
            if !Store.trial { defaults.set(true, forKey: "placed-" + card) }
        }
        if !Store.trial { defaults.set(standard, forKey: "offeredCards") }
        if !Store.trial, defaults.data(forKey: "layout") != nil { defaults.set(try? JSONEncoder().encode(saved), forKey: "layout") }
        layout = saved
        node = defaults.string(forKey: "node") ?? "mean"
        ayanamsa = defaults.string(forKey: "ayanamsa") ?? "lahiri"
        style = ChartStyle(rawValue: defaults.string(forKey: "style") ?? "") ?? .south
        showHelp = defaults.object(forKey: "showHelp") as? Bool ?? true
        if let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode([Birth].self, from: data) {
            births = saved.map { $0.settled }
        } else {
            // a first run opens on one example, so the window shows a chart rather than an empty list
            births = [Birth(name: "Example: New Delhi", date: "2000-01-01", time: "17:30:00", zone: "Asia/Kolkata", place: "New Delhi, India", latitude: 28.6139, longitude: 77.209).settled]
        }
        current = births.first?.id
    }

    private func save() {
        // keys in one order, so the file reads the same from one save to the next
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        guard !ephemeral, let data = try? encoder.encode(births) else { return }
        try? data.write(to: file, options: .atomic)
    }

    var engine: Engine {
        Engine(root: URL(fileURLWithPath: defaults.string(forKey: "enginePath") ?? Engine.defaultRoot),
               kernel: URL(fileURLWithPath: defaults.string(forKey: "kernelPath") ?? Engine.defaultKernel))
    }
    var index: Int? { births.firstIndex { $0.id == current } }
    var birth: Birth? { index.map { births[$0] } }
    var zone: TimeZone { birth?.timeZone ?? .current }
    /// the Julian day the desk stands at: the moment under view, or the birth
    var viewDay: Double? { moment.map { $0.timeIntervalSince1970 / 86400 + 2440587.5 } ?? chart?.jd }
    var atBirth: Bool { moment == nil }

    // MARK: births

    func add() {
        let birth = Birth().settled
        births.append(birth)
        current = birth.id
        editBirth()
    }

    /// bring the birth data form into view
    func editBirth() {
        workspace = "Overview"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.showCard = "birth" }
    }
    /// the report was asked for from the sidebar: the window writes it
    @Published var reportAsked = 0

    /// A chart to explore with: an arbitrary moment and place, not a real person's birth.
    func addSample(_ name: String, date: String, time: String, zone: String, place: String, latitude: Double, longitude: Double) {
        let birth = Birth(name: "Sample: " + name, date: date, time: time, zone: zone, place: place, latitude: latitude, longitude: longitude).settled
        births.append(birth)
        current = birth.id
    }

    /// Add a chart of a public figure as a published reading gives it, with the dated events of the life.
    /// It carries its own ayanamsa, so a reading's dates can be followed without changing other charts.
    func addPublic(_ key: String) {
        guard let entry = PublicCharts.all.first(where: { $0.key == key }) else { return }
        var birth = entry.birth.settled
        birth.id = UUID()
        births.append(birth)
        current = birth.id
    }
    /// while set, nothing is written to the saved charts: used when a public chart is opened only to be looked at
    var ephemeral = false

    func remove(_ id: Birth.ID) {
        births.removeAll { $0.id == id }
        if current == id { current = births.first?.id }
    }

    // MARK: readings

    func readNatal() {
        applySettings()
        guard let birth else { chart = nil; return }
        guard let jd = birth.julianDay, let zoneHours = birth.zoneHours else {
            problem = "The date reads as YYYY-MMM-DD (1971-Mar-11), the time as HH:MM:SS, and the zone as a name like Asia/Kolkata."
            return
        }
        let engine = engine, node = node, ayanamsa = ayanamsa, day = jd + rectify / 86400, id = birth.id
        natalFeed.submit({ Result { try engine.chart(julianDay: day, latitude: birth.latitude, longitude: birth.longitude, node: node, ayanamsa: ayanamsa, zoneHours: zoneHours) } }) { result in
            guard id == self.current else { return }
            switch result {
            case .success(let chart): self.chart = chart; self.problem = nil
            case .failure(let error): self.problem = error.localizedDescription
            }
        }
    }

    func readSky() {
        guard let moment, let birth else { sky = nil; return }
        let engine = engine, node = node, ayanamsa = ayanamsa
        let zoneHours = Double(skyZone.secondsFromGMT(for: moment)) / 3600, day = moment.timeIntervalSince1970 / 86400 + 2440587.5
        let latitude = here?.latitude ?? birth.latitude, longitude = here?.longitude ?? birth.longitude
        skyFeed.submit({ Result { try engine.chart(julianDay: day, latitude: latitude, longitude: longitude, node: node, ayanamsa: ayanamsa, zoneHours: zoneHours, dasha: false) } }) { result in
            guard self.moment != nil else { return }
            switch result {
            case .success(let chart): self.sky = chart; self.problem = nil
            case .failure(let error): self.problem = error.localizedDescription
            }
        }
    }

    // MARK: time

    func go(to julianDay: Double) { moment = Names.date(julianDay: julianDay) }
    func goNow() { rectifying = false; moment = Date() }
    func goBirth() { moment = nil }

    /// Move the moment under view, or, while rectifying, the birth time itself.
    func step(seconds: Double) {
        if rectifying { rectify += seconds; return }
        guard let base = moment ?? birth?.moment else { return }
        moment = base.addingTimeInterval(seconds)
    }

    /// Write the rectified time into the birth.
    func applyRectify() {
        guard let index, let old = births[index].moment, let zone = births[index].timeZone else { return }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = zone
        let new = old.addingTimeInterval(rectify)
        formatter.dateFormat = "yyyy-MM-dd"
        let date = Birth.writtenDate(formatter.string(from: new)) ?? formatter.string(from: new)
        formatter.dateFormat = "HH:mm:ss"
        let time = formatter.string(from: new)
        rectify = 0
        births[index].date = date
        births[index].time = time
    }

    // MARK: cards

    var cards: [String] { layout[workspace] ?? Store.standardLayout[workspace] ?? [] }

    func addCard(_ id: String) {
        var list = cards
        if !list.contains(id) { list.append(id) }
        layout[workspace] = list
    }
    func removeCard(_ id: String) { layout[workspace] = cards.filter { $0 != id } }
    /// Put a card where another stands: after it when it came from before, before it when it came from after.
    func moveCard(_ id: String, onto other: String) {
        var list = cards
        guard id != other, let from = list.firstIndex(of: id), let to = list.firstIndex(of: other) else { return }
        list.remove(at: from)
        list.insert(id, at: to)
        layout[workspace] = list
    }
    func moveCard(_ id: String, by offset: Int) {
        var list = cards
        guard let at = list.firstIndex(of: id), list.indices.contains(at + offset) else { return }
        list.swapAt(at, at + offset)
        layout[workspace] = list
    }
    func resetLayout() { layout[workspace] = Store.standardLayout[workspace] ?? [] }

    // MARK: place

    /// Set the place a later sky is read from by its name; an empty name returns to the birth place. The name is sent to Apple's geocoder.
    func lookUpHere(_ name: String) {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { here = nil; return }
        CLGeocoder().geocodeAddressString(name) { marks, error in
            Task { @MainActor in
                guard let mark = marks?.first, let location = mark.location, let zone = mark.timeZone else { self.problem = "The place was not found: \(error?.localizedDescription ?? "no match")"; return }
                let full = [mark.locality, mark.administrativeArea, mark.country].compactMap { $0 }.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.joined(separator: ", ")
                self.here = Here(place: full.isEmpty ? name : full, latitude: (location.coordinate.latitude * 10000).rounded() / 10000, longitude: (location.coordinate.longitude * 10000).rounded() / 10000, zone: zone.identifier)
                self.problem = nil
            }
        }
    }

    /// Fill latitude, longitude and time zone from the place's name. The name is sent to Apple's geocoder.
    func lookUpPlace() {
        guard let index, !births[index].place.isEmpty else { return }
        let id = births[index].id
        CLGeocoder().geocodeAddressString(births[index].place) { marks, error in
            Task { @MainActor in
                guard let at = self.births.firstIndex(where: { $0.id == id }) else { return }
                guard let mark = marks?.first, let location = mark.location else {
                    self.problem = "The place was not found: \(error?.localizedDescription ?? "no match")"
                    return
                }
                self.births[at].latitude = (location.coordinate.latitude * 10000).rounded() / 10000
                self.births[at].longitude = (location.coordinate.longitude * 10000).rounded() / 10000
                if let zone = mark.timeZone { self.births[at].zone = zone.identifier }
                // the place is written out as it was matched: town, region, country
                let full = [mark.locality, mark.administrativeArea, mark.country].compactMap { $0 }.reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }.joined(separator: ", ")
                if !full.isEmpty { self.births[at].place = full }
                self.problem = nil
            }
        }
    }
}
