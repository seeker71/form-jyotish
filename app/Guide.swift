import SwiftUI

/// A link that takes the reader somewhere: to a workspace, with something picked.
struct GoLink: View {
    @EnvironmentObject var store: Store
    var title: String
    var workspace: String?
    var pick: Pick?
    var now = false

    var body: some View {
        Button {
            if let workspace { store.workspace = workspace }
            if let pick { store.pick = pick }
            if now { store.goNow() }
        } label: { Label(title, systemImage: "arrow.right.circle") }
            .buttonStyle(.link)
            .help(workspace.map { "Opens the \($0) workspace" } ?? "Shows this in the inspector")
    }
}

/// The order in which a chart is read, each step with a way to see it in this chart.
struct GuideCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    private struct Step: Identifiable {
        let id: Int
        let title: String
        let words: String
        let link: GoLink
    }

    private var steps: [Step] {
        let running = chart.dasha.first { $0.holds(store.viewDay ?? chart.jd) }
        let period: Pick? = running.map { .period(lords: [$0.lord], start: $0.start, end: $0.end) }
        return [
            Step(id: 1, title: "Start from the lagna", words: "The sign rising in the east at birth is the first house, and every other house is counted from it. Its lord carries the whole chart.",
                 link: GoLink(title: "Show the lagna", workspace: "Overview", pick: .sign(chart.asc.sign))),
            Step(id: 2, title: "Find the Moon", words: "The Moon is the mind. Its sign is read as a second lagna, and its nakshatra decides which dasha life begins in.",
                 link: GoLink(title: "Show the Moon", workspace: "Overview", pick: .graha("Mo"))),
            Step(id: 3, title: "Read the houses", words: "Each house is an area of life. For each, look at its sign, where its lord has gone, who stands in it and who looks at it.",
                 link: GoLink(title: "Go to the houses below", workspace: "Guide", pick: .sign(chart.asc.sign))),
            Step(id: 4, title: "Weigh each graha", words: "A graha gives according to its condition: its dignity in its sign, the house it is in, who aspects it, and its measured strength.",
                 link: GoLink(title: "Open Strength", workspace: "Strength", pick: .graha("Su"))),
            Step(id: 5, title: "Notice the yogas", words: "Certain combinations have names and known tendencies. They colour the chart but do not replace reading the houses.",
                 link: GoLink(title: "Open Yogas", workspace: "Yogas")),
            Step(id: 6, title: "Look closer with the vargas", words: "Divisional charts examine one area in finer detail. The navamsa is read beside the birth chart for every question.",
                 link: GoLink(title: "Open Vargas", workspace: "Vargas")),
            Step(id: 7, title: "Ask when", words: "The dashas say whose time it is. A graha's promise in the chart comes forward in its own periods.",
                 link: GoLink(title: "Open Dasha", workspace: "Dasha", pick: period)),
            Step(id: 8, title: "See what is passing", words: "Transits show the present sky over the birth chart. Slow grahas, Saturn and Jupiter above all, set the season; they act within what the dasha allows.",
                 link: GoLink(title: "Open Transits at the present", workspace: "Transits", now: true)),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Button { store.tour(to: 0) } label: {
                    Label(store.tourAt == nil ? "Start the walk-through" : "Restart the walk-through", systemImage: "figure.walk")
                        .font(Ink.serif(15, .medium)).foregroundStyle(Ink.ivory)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(Capsule().fill(Ink.navy))
                }
                .buttonStyle(.plain)
                .help("Eleven steps. The desk opens each workspace and picks what the step speaks of, in this chart; the words stand at the head of the panel on the right.")
                Text("—").foregroundStyle(Ink.champagne)
                Text("The desk shows each step in this chart while the panel on the right explains it. Or follow the steps below at your own pace.").font(Ink.serif(13).italic()).foregroundStyle(Ink.navy.opacity(0.85)).fixedSize(horizontal: false, vertical: true)
            }
            VStack(spacing: 0) {
                ForEach(steps) { step in
                    Rectangle().fill(Ink.champagne.opacity(0.55)).frame(height: 1)
                    HStack(alignment: .center, spacing: 16) {
                        Text("\(step.id)").font(Ink.serif(17, .semibold)).foregroundStyle(Ink.gold)
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(Ink.softParchment))
                            .overlay(Circle().stroke(Ink.champagne.opacity(0.6), lineWidth: 1))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(step.title).font(Ink.serif(17, .semibold)).foregroundStyle(Ink.gold)
                            Text(step.words).font(Ink.serif(13)).foregroundStyle(Ink.navy.opacity(0.9)).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 12)
                        BrandLink(link: step.link)
                    }
                    .padding(.vertical, 10)
                }
            }
            Text(Lore.balance).font(Ink.serif(12).italic()).foregroundStyle(Ink.navy.opacity(0.75)).padding(.top, 2)
        }
    }
}

/// A GoLink dressed for the Guide: an ivory capsule edged in champagne gold, a navy arrow and words.
struct BrandLink: View {
    @EnvironmentObject var store: Store
    let link: GoLink
    @State private var hovering = false

    var body: some View {
        Button {
            if let workspace = link.workspace { store.workspace = workspace }
            if let pick = link.pick { store.pick = pick }
            if link.now { store.goNow() }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "arrow.right").font(.system(size: 13, weight: .semibold))
                Text(link.title).font(Ink.serif(14))
                Spacer(minLength: 0)
            }
            .foregroundStyle(Ink.navy)
            .padding(.horizontal, 16).padding(.vertical, 7)
            .frame(width: 280)
            .background(Capsule().fill(hovering ? Ink.softParchment : Ink.parchment.opacity(0.6)))
            .overlay(Capsule().stroke(Ink.champagne, lineWidth: 1.2))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(link.workspace.map { "Opens the \($0) workspace" } ?? "Shows this in the inspector")
    }
}

/// The chart said in plain sentences, each fact linked to where it can be examined.
struct ReadingCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(chart.glance(day: store.viewDay ?? chart.jd, atBirth: store.atBirth)) { line in
                VStack(alignment: .leading, spacing: 3) {
                    Text(line.heading).font(.subheadline).fontWeight(.semibold)
                    Text(line.words).fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        ForEach(line.signs, id: \.self) { sign in
                            Button(Names.rashi(sign)) { store.pick = .sign(sign) }.buttonStyle(.bordered).controlSize(.small).help(Lore.sign(sign))
                        }
                        ForEach(line.grahas, id: \.self) { code in
                            Button(Names.lords[code] ?? code) { store.pick = .graha(code) }.buttonStyle(.bordered).controlSize(.small).tint(Tint.graha(code)).help(Help.graha(code))
                        }
                        if let workspace = line.workspace { GoLink(title: "Open \(workspace)", workspace: workspace, pick: line.pick) }
                    }
                }
            }
            Text(Lore.balance).font(.footnote).foregroundStyle(.secondary)
        }
    }
}

/// The twelve houses: what each covers, and the four things a reader looks at for it.
struct HousesCard: View {
    /// redrawn when the pointer moves: see `Pointer`
    @ObservedObject private var pointer = Pointer.shared
    @EnvironmentObject var store: Store
    let chart: Chart

    var body: some View {
        ScrollView(.horizontal) {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 0) {
                ForEach([("House", 126.0), ("Sign", 80.0), ("Its lord, and where it stands", 176.0), ("Grahas in it", 86.0), ("Aspected by", 84.0), ("Bindus", 44.0)], id: \.0) { title, width in
                    Text(title).font(.caption).foregroundStyle(.secondary).frame(width: width, alignment: .leading).help(Help.term(title) ?? "")
                }
            }
            .padding(.horizontal, 6)
            ForEach(1...12, id: \.self) { house in
                let sign = chart.sign(ofHouse: house), lord = chart.lord(ofHouse: house), lordAt = chart.graha(lord)
                let chosen = store.pick == .sign(sign), near = store.hover == .sign(sign)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        Text("\(house) · \(Lore.houseNames[house - 1])").fontWeight(.medium).frame(width: 126, alignment: .leading)
                        Text(Names.rashi(sign)).frame(width: 160, alignment: .leading)
                        HStack(spacing: 4) {
                            Text(Names.lords[lord] ?? lord).foregroundStyle(Tint.graha(lord)).onTapGesture { store.pick = .graha(lord) }
                            Text(lordAt.map { "in the \(Chart.ordinal(chart.house(ofSign: $0.sign)))" + ($0.status.map { s in s == "Neutr." ? "" : ", \(s)" } ?? "") } ?? "").foregroundStyle(.secondary)
                        }
                        .frame(width: 176, alignment: .leading)
                        Text(chart.occupants(ofHouse: house).map(\.id).joined(separator: " ")).frame(width: 86, alignment: .leading)
                        Text(chart.aspecting(sign: sign).joined(separator: " ")).frame(width: 84, alignment: .leading)
                        Text("\(chart.sarva[sign])").foregroundStyle(chart.sarva[sign] >= 30 ? AnyShapeStyle(Ink.jade) : chart.sarva[sign] <= 24 ? AnyShapeStyle(Ink.vermilion) : AnyShapeStyle(.primary))
                            .frame(width: 44, alignment: .leading)
                    }
                    if store.showHelp || chosen {
                        Text("\(Lore.houses[house - 1].prefix(1).uppercased() + Lore.houses[house - 1].dropFirst()). It is \(Lore.houseKind(house))." + (chosen ? " " + Lore.matterLine(house) : ""))
                            .font(.footnote).foregroundStyle(.secondary).frame(width: 596, alignment: .leading).fixedSize(horizontal: false, vertical: true)
                    }
                    if chosen { HouseJudgement(chart: chart, house: house).frame(width: 596, alignment: .leading).padding(.top, 4) }
                }
                .padding(.vertical, 3).padding(.horizontal, 6)
                .background(RoundedRectangle(cornerRadius: 5).fill(Ink.accent.opacity(chosen ? 0.22 : near ? 0.09 : 0)))
                .contentShape(Rectangle())
                .onTapGesture { store.pick = .sign(sign) }
                .onHover { inside in store.hover = inside ? .sign(sign) : (store.hover == .sign(sign) ? nil : store.hover) }
            }
        }
        .monospacedDigit()
        }
    }
}
