import SwiftUI

/// Vimshottari as a timeline: rows for mahadasha, antardasha and finer levels as the span narrows.
/// Dragging along it moves the moment under view; a click also picks the period under the pointer.
struct DashaTimeline: View {
    @EnvironmentObject var store: Store
    let chart: Chart
    /// years shown
    @State private var span = 120.0
    /// Julian day at the left edge
    @State private var start = 0.0

    private static let spans: [(name: String, years: Double)] = [("120 y", 120), ("30 y", 30), ("6 y", 6), ("1 y", 1), ("6 w", 0.115)]
    private static let levelNames = ["Mahadasha", "Antardasha", "Pratyantardasha", "Sookshma"]
    private let rowHeight: CGFloat = 24

    private var days: Double { span * 365.25 }
    private var last: Double { chart.dasha.last?.end ?? chart.jd + 120 * 365.25 }
    private var levels: Int { span > 30 ? 2 : span > 6 ? 3 : 4 }

    private func recentre() {
        let centre = store.viewDay ?? chart.jd
        start = min(max(chart.jd, centre - days / 2), max(chart.jd, last - days))
    }

    /// the periods of each level that reach into the window, each with its lords from the mahadasha down
    private var rows: [[(lords: [String], period: Period)]] {
        let inside = { (p: Period) in p.end > start && p.start < start + days }
        var result: [[(lords: [String], period: Period)]] = [chart.dasha.filter(inside).map { ([$0.lord], $0) }]
        for _ in 1..<levels {
            result.append(result[result.count - 1].flatMap { parent in Vimshottari.parts(of: parent.period).filter(inside).map { (parent.lords + [$0.lord], $0) } })
        }
        return result
    }

    var body: some View {
        let rows = rows
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Picker("Span", selection: $span) { ForEach(Self.spans, id: \.years) { Text($0.name).tag($0.years) } }
                    .pickerStyle(.segmented).labelsHidden().frame(width: 280)
                    .help("How much time the timeline shows; narrower spans show finer periods")
                Text("Drag to move through time; click a period to pick it.").font(.footnote).foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                let width = geo.size.width
                Canvas { context, _ in
                    for (level, row) in rows.enumerated() {
                        let y = CGFloat(level) * rowHeight
                        for entry in row {
                            let x0 = max(0, (entry.period.start - start) / days * width), x1 = min(width, (entry.period.end - start) / days * width)
                            let rect = CGRect(x: x0, y: y + 1, width: max(0.5, x1 - x0), height: rowHeight - 2)
                            let picked = store.pick == .period(lords: entry.lords, start: entry.period.start, end: entry.period.end)
                            context.fill(Path(rect), with: .color(Tint.graha(entry.period.lord).opacity(picked ? 0.6 : 0.28)))
                            context.stroke(Path(rect), with: .color(picked ? Ink.accent : .primary.opacity(0.25)), lineWidth: picked ? 2 : 0.5)
                            if rect.width > 24 {
                                let name = rect.width > 70 ? (Names.lords[entry.period.lord] ?? entry.period.lord) : entry.period.lord
                                context.draw(Text(name).font(.system(size: 11)), at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
                            }
                        }
                    }
                    if let day = store.viewDay, day >= start, day <= start + days {
                        let x = (day - start) / days * width
                        var line = Path(); line.move(to: CGPoint(x: x, y: 0)); line.addLine(to: CGPoint(x: x, y: CGFloat(rows.count) * rowHeight))
                        context.stroke(line, with: .color(Ink.accent), lineWidth: 2)
                    }
                }
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { value in store.go(to: min(max(chart.jd, start + Double(value.location.x / width) * days), last - 0.001)) }
                    .onEnded { value in
                        guard abs(value.translation.width) < 3 else { return }
                        let level = Int(value.location.y / rowHeight), day = start + Double(value.location.x / width) * days
                        if rows.indices.contains(level), let hit = rows[level].first(where: { $0.period.holds(day) }) {
                            store.pick = .period(lords: hit.lords, start: hit.period.start, end: hit.period.end)
                        }
                    })
                .accessibilityLabel("Vimshottari timeline")
            }
            .frame(height: CGFloat(rows.count) * rowHeight)
            HStack {
                Text(Names.date(julianDay: start).formatted(date: .abbreviated, time: .omitted))
                Spacer()
                Text(Self.levelNames.prefix(rows.count).joined(separator: " · "))
                Spacer()
                Text(Names.date(julianDay: start + days).formatted(date: .abbreviated, time: .omitted))
            }
            .font(.caption).foregroundStyle(.secondary)
        }
        .onAppear { recentre() }
        .onChanged(of: span) { recentre() }
        .onChanged(of: chart.jd) { recentre() }
        .onChanged(of: store.viewDay) { if let day = store.viewDay, day < start || day > start + days { recentre() } }
    }
}

/// One Vimshottari period that opens into its nine parts, down to the sookshma dasha.
/// The column widths shared by the header and every row, so nested periods line up under their mahadasha.
private enum DashaColumns {
    static let arrow: CGFloat = 14, dasha: CGFloat = 96, nakshatra: CGFloat = 150, pada: CGFloat = 30, lord: CGFloat = 24
    static let dates: CGFloat = 196, age: CGFloat = 44, gap: CGFloat = 8
}

/// One period as a row of the table: its lord with that graha's nakshatra, pada and four lords, then its dates and
/// the person's age when it begins. Its arrow opens the nine parts beneath it, in the same columns.
struct DashaNode: View {
    @EnvironmentObject var store: Store
    let chart: Chart
    let period: Period
    let lords: [String]
    @State private var open = false

    private var birth: Double { chart.jd }
    private var name: String { lords.map { Names.lords[$0] ?? $0 }.joined(separator: "–") }
    private var pick: Pick { .period(lords: lords, start: period.start, end: period.end) }

    var body: some View {
        let format = Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: store.zone)
        let running = store.viewDay.map(period.holds) ?? false
        let g = chart.graha(period.lord), depth = CGFloat(lords.count - 1)
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: DashaColumns.gap) {
                Group {
                    if lords.count < 4 {
                        Button { open.toggle() } label: { Image(systemName: open ? "chevron.down" : "chevron.right") }
                            .buttonStyle(.plain).accessibilityLabel(open ? "Collapse \(name)" : "Expand \(name)")
                    } else { Color.clear }
                }
                .frame(width: DashaColumns.arrow).padding(.leading, depth * 10)
                // the chain of lords, the running one in its colour
                HStack(spacing: 0) {
                    ForEach(Array(lords.enumerated()), id: \.offset) { index, code in
                        Text((index == 0 ? "" : "–") + code).foregroundStyle(index == lords.count - 1 ? Tint.graha(code) : .secondary)
                    }
                }
                .fontWeight(lords.count == 1 || running ? .bold : .regular)
                .frame(width: DashaColumns.dasha - depth * 10, alignment: .leading).help(name)
                Text(g?.nak_name ?? "").frame(width: DashaColumns.nakshatra, alignment: .leading)
                Text(g.map { "\($0.pada)" } ?? "").frame(width: DashaColumns.pada, alignment: .trailing)
                ForEach(Array([g?.rasi_lord, g?.nak_lord, g?.sub_lord, g?.sub_sub].enumerated()), id: \.offset) { _, lord in
                    Text(lord ?? "").foregroundStyle(Tint.graha(lord ?? "")).frame(width: DashaColumns.lord, alignment: .leading).help(Names.lords[lord ?? ""] ?? "")
                }
                Text("\(Names.date(julianDay: max(period.start, birth)).formatted(format)) – \(Names.date(julianDay: period.end).formatted(format))")
                    .foregroundStyle(.secondary).frame(width: DashaColumns.dates, alignment: .leading)
                Text(String(format: "%.1f", max(0, (period.start - birth) / 365.25))).foregroundStyle(.secondary).frame(width: DashaColumns.age, alignment: .trailing)
            }
            .fontWeight(running ? .bold : .regular)
            .padding(.vertical, 1).padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 5).fill(Ink.accent.opacity(store.pick == pick ? 0.25 : running ? 0.1 : 0)))
            .contentShape(Rectangle())
            .onTapGesture { store.pick = pick }
            if open {
                ForEach(Vimshottari.parts(of: period).filter { $0.end > birth }) { part in
                    DashaNode(chart: chart, period: part, lords: lords + [part.lord])
                }
            }
        }
    }
}

/// The Vimshottari periods as one table: each period's lord, that graha's nakshatra, pada and four lords, the
/// period's dates and the age at which it begins, with every level opening in place.
struct DashaList: View {
    let chart: Chart

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: DashaColumns.gap) {
                Color.clear.frame(width: DashaColumns.arrow, height: 1)
                Text("Dasha").frame(width: DashaColumns.dasha, alignment: .leading)
                Text("Nakshatra").frame(width: DashaColumns.nakshatra, alignment: .leading)
                Text("Pada").frame(width: DashaColumns.pada, alignment: .trailing)
                ForEach([("RL", "rasi lord"), ("NL", "nakshatra lord"), ("SL", "sub lord (KP)"), ("SS", "sub-sub lord (KP)")], id: \.0) { short, long in
                    Text(short).frame(width: DashaColumns.lord, alignment: .leading).help("The graha's " + long)
                }
                Text("Dates").frame(width: DashaColumns.dates, alignment: .leading)
                Text("Age").frame(width: DashaColumns.age, alignment: .trailing).help("Age in years when the period begins")
            }
            .font(.caption).foregroundStyle(.secondary).padding(.horizontal, 4).padding(.bottom, 2)
            ForEach(chart.dasha.filter { $0.end > chart.jd }) { maha in
                DashaNode(chart: chart, period: maha, lords: [maha.lord])
            }
            Text("Each row gives the period's lord with that graha's nakshatra and pada at birth. RL rasi lord and NL nakshatra lord, as Light on Life reads them; SL sub lord and SS sub-sub lord from Krishnamurti Paddhati (KP), which divides each nakshatra again in the Vimshottari proportions. Age is the age when the period begins.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.top, 6)
        }
        .monospacedDigit()
    }
}

/// What the RL, NL, SL and SS columns of the Vimshottari periods mean. RL and NL are read in Light on Life; SL and
/// SS come from Krishnamurti Paddhati and are marked as outside the book.
struct DashaLordsCard: View {
    private func entry(_ code: String, _ name: String, kp: Bool, _ lines: [(String, String)]) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                Text("\(code) – \(name)").fontWeight(.semibold)
                if kp {
                    Text("KP · not in Light on Life").font(.caption2).fontWeight(.bold).foregroundStyle(.white)
                        .padding(.horizontal, 6).padding(.vertical, 1).background(Capsule().fill(Catalog.additionTint))
                }
            }
            ForEach(lines, id: \.0) { head, words in
                (Text(head + ": ").fontWeight(.medium) + Text(words)).fixedSize(horizontal: false, vertical: true).padding(.leading, 12)
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            entry("RL", "Rasi lord (the dispositor)", kp: false, [
                ("What it is", "The graha that rules the sign a graha occupies (a graha in Capricorn has Saturn as its RL)."),
                ("Function", "The graha's landlord: a guest acts through its host's condition. A strong, well-placed RL supports the graha; a weak RL hampers it even when the graha itself is strong."),
                ("Light on Life", "The primary layer, read first for every graha, and first for Rahu and Ketu.")])
            entry("NL", "Nakshatra lord", kp: false, [
                ("What it is", "The graha ruling the nakshatra a graha occupies, in Vimshottari order: Ketu, Venus, Sun, Moon, Mars, Rahu, Jupiter, Saturn, Mercury."),
                ("Function", "Colours the graha's deeper motive and the flavour of its results, and ties it to the dasha system, which begins from the Moon's nakshatra lord."),
                ("Light on Life", "The second layer; for Rahu and Ketu, the dispositor first, then the nakshatra lord.")])
            entry("SL", "Sub lord", kp: true, [
                ("What it is", "Each nakshatra (13°20′) is split into nine unequal parts in proportion to the Vimshottari years; the ruler of the part a graha falls in is its SL."),
                ("Function", "Said to decide whether a graha's promise actually manifests, and whether favourably; used for finer timing of events."),
                ("Source", "Krishnamurti Paddhati (KP), not Light on Life.")])
            entry("SS", "Sub-sub lord", kp: true, [
                ("What it is", "Each sub split again into nine, in the same proportions."),
                ("Function", "A finer layer still, for exact timing."),
                ("Source", "KP only.")])
            (Text("Together, broad to fine: ").fontWeight(.semibold) + Text("RL is where, and under whose authority; NL is the underlying drive and the link to timing; SL and SS are KP's fine-tuning of the outcome."))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
