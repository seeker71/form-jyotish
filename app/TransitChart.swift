import SwiftUI

/// The sky by itself, in the houses of the birth lagna: no birth position stands in it, so it reads cleanly
/// beside the Rasi chart. It shows the moment the time bar stands at; while the bar stands at the birth, it
/// shows the sky of now and reads it again every five minutes.
struct TransitChart: View {
    @EnvironmentObject var store: Store
    let natal: Chart
    @State private var now: Chart?
    @State private var readAt: Date?
    @State private var problem: String?
    /// count the houses from the birth Moon in place of the lagna
    @AppStorage("transitFromMoon") private var fromMoon = false

    /// what the reading of now depends on: a change in any of it reads the sky again
    private var key: String { "\(natal.jd) \(store.node) \(store.ayanamsa) \(store.here?.place ?? "") \(store.moment == nil)" }

    private func readNow() async {
        guard store.moment == nil, let birth = store.birth else { return }
        let engine = store.engine, node = store.node, ayanamsa = store.ayanamsa, at = Date()
        let zoneHours = Double(store.skyZone.secondsFromGMT(for: at)) / 3600, day = at.timeIntervalSince1970 / 86400 + 2440587.5
        let latitude = store.here?.latitude ?? birth.latitude, longitude = store.here?.longitude ?? birth.longitude
        let result = await Task.detached { Result { try engine.chart(julianDay: day, latitude: latitude, longitude: longitude, node: node, ayanamsa: ayanamsa, zoneHours: zoneHours) } }.value
        switch result {
        case .success(let chart): now = chart; readAt = at; problem = nil
        case .failure(let error): problem = error.localizedDescription
        }
    }

    private func marks(_ sky: Chart) -> [Int: [ChartMark]] {
        var bySign: [Int: [ChartMark]] = [natal.asc.sign: [ChartMark(code: "As", label: "As", sign: natal.asc.sign, note: "The birth lagna's sign")]]
        if fromMoon, let moon = natal.graha("Mo") { bySign[moon.sign, default: []].append(ChartMark(code: "As", label: "Janma", sign: moon.sign, note: "The birth Moon's sign (Janma rasi), counted here as the 1st house")) }
        for g in sky.grahas {
            let back = g.retro && g.id != "Ra" && g.id != "Ke"
            bySign[g.sign, default: []].append(ChartMark(code: g.id, label: "\(g.id)\(back ? "℞" : "")\(g.burnt.isEmpty ? "" : " c") \(ChartMark.degrees(g.deg, minutes: store.chartMinutes))", retro: back,
                                                         note: "\(Names.lords[g.id] ?? g.id) in the sky of this moment, in \(Names.rashi(g.sign))\(back ? ". Retrograde." : ".")"))
        }
        return bySign
    }

    private func legend(_ code: String?, sky: Chart, aspected: [Int], owned: [Int]) -> String {
        let rest = "Point at a graha to tint the signs it aspects from the sky and rules."
        guard let code, sky.graha(code) != nil else { return rest }
        let name = Names.lords[code] ?? code
        let parts = [aspected.isEmpty ? nil : "orange: the signs \(name) aspects now", owned.isEmpty ? nil : "green: the signs \(name) rules"].compactMap { $0 }
        return parts.isEmpty ? rest : parts.joined(separator: " · ")
    }

    var body: some View {
        // the time bar's moment when it stands away from the birth, else the sky of now
        let sky = store.moment == nil ? now : store.sky, at = store.moment ?? readAt
        VStack(alignment: .leading, spacing: 6) {
            Picker("Houses from", selection: $fromMoon) { Text("From the lagna").tag(false); Text("From the Moon").tag(true) }
                .pickerStyle(.segmented).labelsHidden().frame(width: 260)
                .help("Count the houses from the birth lagna, for what happens, or from the birth Moon, for how it is felt")
            if let sky {
                // pointing at a graha tints the signs it aspects from where it stands in the sky, and the signs it rules
                let code = store.focus?.graha
                let aspected = code.map { sky.aspectedSigns(by: $0) } ?? []
                let owned = code.map { c in (0..<12).filter { Chart.signLords[$0] == c } } ?? []
                ChartView(style: store.style, title: "", ascSign: fromMoon ? (natal.graha("Mo")?.sign ?? natal.asc.sign) : natal.asc.sign, marks: marks(sky), aspected: aspected, owned: owned)
                Text(legend(code, sky: sky, aspected: aspected, owned: owned)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            } else {
                Text(problem ?? "Reading the sky…").foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 120)
            }
            if let at {
                Text("\(store.moment == nil ? "Now" : "The time bar's moment"): \(at.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, timeZone: store.skyZone))) · houses from the birth \(fromMoon ? "Moon" : "lagna")")
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .task(id: key) {
            while !Task.isCancelled {
                await readNow()
                try? await Task.sleep(nanoseconds: 300_000_000_000)
            }
        }
    }
}
