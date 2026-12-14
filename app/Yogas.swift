import SwiftUI

/// The yogas the chart holds, grouped by kind, each with the rule it met.
struct YogaList: View {
    @EnvironmentObject var store: Store
    let chart: Chart
    @State private var over: String?

    private var groups: [(name: String, yogas: [Yoga])] {
        var order: [String] = []
        for yoga in chart.yogas where !order.contains(yoga.group) { order.append(yoga.group) }
        return order.map { group in (group, chart.yogas.filter { $0.group == group }) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Lore.yogaPrinciple).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if chart.yogas.isEmpty { Text("None of the yogas the engine knows is formed in this chart.").foregroundStyle(.secondary) }
            ForEach(groups, id: \.name) { group in
                VStack(alignment: .leading, spacing: 3) {
                    Text(group.name).font(.subheadline).fontWeight(.semibold).foregroundStyle(.secondary)
                    ForEach(group.yogas) { yoga in
                        let chosen = store.pick?.graha.map(yoga.grahas.contains) ?? false
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(yoga.name).fontWeight(.semibold)
                                if Lore.yogaBeyondBook(yoga.name) {
                                    Text("not in Light on Life").font(.caption2).fontWeight(.bold).foregroundStyle(.white).padding(.horizontal, 6).padding(.vertical, 1).background(Capsule().fill(Catalog.additionTint))
                                        .help("Light on Life does not name this yoga; it is read here from other classical sources.")
                                }
                                ForEach(yoga.grahas, id: \.self) { code in
                                    Text(code).font(.callout).fontWeight(.medium).foregroundStyle(Tint.graha(code))
                                        .onTapGesture { store.pick = .graha(code) }.help(Help.graha(code))
                                }
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(yoga.why + ".").foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                                if let meaning = Lore.yogaMeaning(yoga, in: chart) {
                                    (Text("Tradition: ").fontWeight(.medium) + Text(meaning.tradition)).fixedSize(horizontal: false, vertical: true)
                                    (Text("Read as: ").fontWeight(.medium) + Text(meaning.reading)).fixedSize(horizontal: false, vertical: true)
                                }
                                if let standing = Lore.yogaStanding(yoga, in: chart) { Text(standing).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                            }
                            .padding(.leading, 12)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 2).padding(.horizontal, 6)
                        .background(RoundedRectangle(cornerRadius: 5).fill(Ink.accent.opacity(chosen ? 0.2 : over == yoga.id ? 0.1 : 0)))
                        .contentShape(Rectangle())
                        .onTapGesture { if Lore.yogaMeaning(yoga.name) != nil { store.lookedUp = yoga.name } else if let first = yoga.grahas.first { store.pick = .graha(first) } }
                        .onHover { inside in
                            if inside { over = yoga.id; store.glow = yoga.grahas } else if over == yoga.id { over = nil; store.glow = [] }
                        }
                        .help("Its grahas light up in every chart. Click for the yoga's rule and meaning; click a graha's letters to pick the graha.")
                    }
                }
            }
        }
    }
}

/// Which signs each graha looks at in full, and which grahas stand there.
struct AspectTable: View {
    let chart: Chart
    private let widths: [CGFloat] = [112, 250, 220]

    var body: some View {
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: 1) {
                PickRow(pick: nil, cells: zip(["Graha", "Aspects the signs", "And the grahas there"], widths).map { ($0, $1) }, header: true)
                ForEach(chart.grahas.filter { $0.id != "Ur" && $0.id != "Ne" && $0.id != "Pl" }) { g in
                    let signs = chart.aspectedSigns(by: g.id)
                    let seen = (chart.grahas + chart.outer).filter { signs.contains($0.sign) }.map(\.id)
                    PickRow(pick: .graha(g.id), cells: zip([g.name, signs.map { Names.rashi($0) }.joined(separator: ", "), seen.isEmpty ? "none" : seen.joined(separator: ", ")], widths).map { ($0, $1) },
                            tint: Tint.graha(g.id), retro: g.retro)
                }
            }
        }
    }
}

/// The state each graha is in by age (Baladi), the avastha Light on Life teaches.
struct AvasthaTable: View {
    let chart: Chart
    private let widths: [CGFloat] = [112, 200]

    var body: some View {
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: 1) {
                PickRow(pick: nil, cells: zip(["Graha", "Baladi · by age"], widths).map { ($0, $1) }, header: true)
                ForEach(chart.grahas.prefix(7)) { g in
                    PickRow(pick: .graha(g.id), cells: zip([g.name, Help.avastha(g.baladi ?? "")], widths).map { ($0, $1) },
                            tint: Tint.graha(g.id), retro: g.retro)
                }
                Text("Baladi, the state by age, is the avastha Light on Life teaches.")
                    .font(.caption).foregroundStyle(.secondary).padding(.top, 4)
            }
        }
    }
}

/// The nabhasa yogas: the shape the seven grahas make in the sky. They come from Brihat Jataka and BPHS, not Light
/// on Life, so they stay on this card alone and are read nowhere else in the app.
struct NabhasaList: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("These come from Brihat Jataka and BPHS, not Light on Life, and are kept apart from the book's yogas.").font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            let found = chart.nabhasa ?? []
            if found.isEmpty { Text("No nabhasa yoga is formed in this chart.").foregroundStyle(.secondary) }
            ForEach(found) { yoga in
                VStack(alignment: .leading, spacing: 2) {
                    Text(yoga.name).fontWeight(.semibold)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(yoga.why + ".").foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        if let meaning = Lore.yogaMeaning(yoga, in: chart) {
                            (Text("Tradition: ").fontWeight(.medium) + Text(meaning.tradition)).fixedSize(horizontal: false, vertical: true)
                            (Text("Read as: ").fontWeight(.medium) + Text(meaning.reading)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.leading, 12)
                }
            }
        }
    }
}
