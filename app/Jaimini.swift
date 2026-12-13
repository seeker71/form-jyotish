import SwiftUI

extension Lore {
    /// the seven chara karakas in order, each with what it stands for
    static let karakas: [(code: String, name: String, words: String)] = [
        ("AK", "Atmakaraka", "the self: the graha furthest through its sign, read as the chart's chief and the soul's own direction"),
        ("AmK", "Amatyakaraka", "the significator of mind, as Light on Life names it"),
        ("BK", "Bhratrikaraka", "siblings and companions; in some teachings also the guru"),
        ("MK", "Matrikaraka", "the mother, nurture and the home"),
        ("PK", "Putrakaraka", "children, students and what one creates"),
        ("GK", "Jnatikaraka", "the significator of other relations"),
        ("DK", "Darakaraka", "the partner: marriage and close alliance"),
    ]
}

extension Lore {
    /// what each chara karaka is for, in order from the atmakaraka
    static let karakaPurpose = [
        "The soul itself: what you are most deeply here to learn and become. Every other karaka serves this one.",
        "The mind: how you think, perceive and decide, the faculty through which the soul's purpose is understood and carried.",
        "Siblings, friends and companions on the way; in some teachings also the guide or guru who helps you grow.",
        "The mother and all that nurtures: your home, your roots, your emotional security and how you care for others.",
        "Children, students and creations: what you bring into being, teach, or leave behind.",
        "Other relations: the wider family, relatives and the people around you beyond parents, siblings, children and partner.",
        "The partner: marriage, close alliances and what you learn through committed relationship.",
    ]
    /// what each graha brings to whichever role it holds
    static let karakaGifts = [
        "Su": "dignity, confidence, leadership and a strong sense of self",
        "Mo": "sensitivity, care, imagination and emotional depth",
        "Ma": "courage, energy, decisiveness and protective strength",
        "Me": "intelligence, communication, adaptability and humour",
        "Ju": "wisdom, faith, generosity and good judgement",
        "Ve": "love, beauty, harmony and enjoyment of life",
        "Sa": "patience, discipline, endurance and a sense of duty",
    ]
    /// the role lived at its best: how to support yourself in its highest expression
    static let karakaBest = [
        "Live by your own values rather than others' approval, and give daily time to whatever helps you know yourself: reflection, prayer or meditation.",
        "Keep the mind clear and steady: feed it well, rest it, and let it serve the soul's direction rather than its restlessness.",
        "Be a loyal friend and a supportive sibling; welcome the teachers who come, and learn from them with humility.",
        "Honour your mother and those who cared for you, make your home a place of peace, and look after your own emotional wellbeing.",
        "Give your creations, students or children the freedom to grow; teach generously and create from love rather than for recognition.",
        "Keep good ties with your wider family and community: give help where it is needed, forgive old wounds, and keep your word.",
        "Treat your partner as an equal and a teacher; keep commitments, communicate honestly, and see the relationship as part of your growth.",
    ]
    /// the graha's own lesson, at its best
    static let karakaBestBy = [
        "Su": "With the Sun here: lead by example and keep your ego in service of something larger.",
        "Mo": "With the Moon here: tend your feelings gently and let care flow both ways.",
        "Ma": "With Mars here: channel energy into discipline and protection, never into anger.",
        "Me": "With Mercury here: keep your word and use your mind to clarify, not to manipulate.",
        "Ju": "With Jupiter here: keep learning, and share your wisdom without preaching.",
        "Ve": "With Venus here: love freely, enjoy simply, and keep desire in balance.",
        "Sa": "With Saturn here: be patient, serve willingly, and accept slow growth as real growth.",
    ]
}

/// The seven chara karakas: the grahas ranked by how far each has come through its sign.
struct KarakaCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    var body: some View {
        let j = chart.jaimini
        VStack(alignment: .leading, spacing: 3) {
            ForEach(Array(j.karakas.enumerated()), id: \.offset) { index, code in
                let g = chart.graha(code), role = Lore.karakas[index]
                VStack(alignment: .leading, spacing: 1) {
                  HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(role.code).fontWeight(.semibold).frame(width: 36, alignment: .leading)
                    Text(role.name).frame(width: 110, alignment: .leading)
                    Text(Names.lords[code] ?? code).fontWeight(.medium).foregroundStyle(Tint.graha(code)).frame(width: 66, alignment: .leading)
                    Text(g.map { Names.dms($0.deg) } ?? "").monospacedDigit().foregroundStyle(.secondary).frame(width: 78, alignment: .leading)
                  }
                  // the role's meaning takes the card's full width under its row, so it reads in a line or two
                  VStack(alignment: .leading, spacing: 2) {
                    (Text("Purpose  ").fontWeight(.semibold) + Text(Lore.karakaPurpose[index]))
                    (Text("Qualities  ").fontWeight(.semibold) + Text("\(Names.lords[code] ?? code) brings \(Lore.karakaGifts[code] ?? "its own nature") to this role."))
                    (Text("Highest expression  ").fontWeight(.semibold) + Text(Lore.karakaBest[index] + " " + (Lore.karakaBestBy[code] ?? "")))
                  }
                  .font(.callout).fixedSize(horizontal: false, vertical: true).padding(.leading, 44)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 2).padding(.horizontal, 6)
                .background(RoundedRectangle(cornerRadius: 5).fill(Ink.accent.opacity(store.pick?.graha == code ? 0.2 : 0)))
                .contentShape(Rectangle())
                .onTapGesture { store.pick = .graha(code) }
            }
            HStack(spacing: 6) {
                Text("Karakamsa: the atmakaraka's navamsa sign is").foregroundStyle(.secondary)
                Button(Names.rashi(j.karakamsa)) { store.pick = .sign(j.karakamsa) }.buttonStyle(.bordered).controlSize(.small)
                Text("the \(Chart.ordinal(chart.house(ofSign: j.karakamsa))) house of the birth chart.").foregroundStyle(.secondary)
            }
            .padding(.top, 4)
        }
    }
}

/// The arudha padas: the image each house casts, as a table and as a chart.
struct ArudhaCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    private func label(_ house: Int) -> String { house == 1 ? "AL" : "A\(house)" }

    var body: some View {
        let padas = chart.jaimini.arudhas
        var marks: [Int: [ChartMark]] = [chart.asc.sign: [ChartMark(code: "As", label: "As", sign: chart.asc.sign)]]
        for house in 1...12 { marks[padas[house - 1], default: []].append(ChartMark(code: label(house), label: label(house), sign: padas[house - 1])) }
        return HStack(alignment: .top, spacing: 12) {
            ChartView(style: store.style, title: "Pada", ascSign: chart.asc.sign, marks: marks).frame(width: 190, height: 190)
            VStack(alignment: .leading, spacing: 1) {
                ForEach(1...12, id: \.self) { house in
                    let sign = padas[house - 1]
                    HStack(spacing: 8) {
                        Text(label(house)).fontWeight(.semibold).frame(width: 32, alignment: .leading)
                        Text("\(Chart.ordinal(house)) · \(Lore.houseNames[house - 1])").lineLimit(1).frame(width: 104, alignment: .leading)
                        Text(Names.rashi(sign)).lineLimit(1).frame(width: 138, alignment: .leading)
                        Text("\(Chart.ordinal(chart.house(ofSign: sign))) house").foregroundStyle(.secondary).lineLimit(1).fixedSize()
                    }
                    .padding(.vertical, 1.5).padding(.horizontal, 6)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Ink.accent.opacity(store.pick == .sign(sign) ? 0.2 : 0)))
                    .contentShape(Rectangle())
                    .onTapGesture { store.pick = .sign(sign) }
                }
                Text("Light on Life, after Jaimini: count the signs from the lagna to its lord, then as many again from the lord; that sign is the Arudha Lagna (AL). It is examined as if it were another birth chart, and where it is the lagna itself, the lagna's promise is reinforced. The same count from any house gives its pada, whose condition corroborates that house's matters.")
                    .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
            }
        }
    }
}

/// The Chara dasha: periods of signs, each with twelve equal sub-periods.
struct CharaDashaCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart
    @State private var open: Set<String> = []

    var body: some View {
        let format = Date.FormatStyle(date: .abbreviated, time: .omitted, timeZone: store.zone)
        let day = store.viewDay ?? chart.jd, periods = chart.jaimini.chara
        VStack(alignment: .leading, spacing: 6) {
            Text("The signs take their turns \(chart.jaimini.forward ? "forward" : "backward") through the zodiac from the lagna. A sign's years are the count from it to its lord.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            if let maha = periods.first(where: { $0.holds(day) }), let antar = maha.antar?.first(where: { $0.holds(day) }) {
                HStack(spacing: 6) {
                    Text("Running \(store.atBirth ? "at birth" : "at the moment under view"):").fontWeight(.medium)
                    Button(Names.rashi(maha.sign)) { store.pick = .sign(maha.sign) }.buttonStyle(.bordered).controlSize(.small)
                    Text("–")
                    Button(Names.rashi(antar.sign)) { store.pick = .sign(antar.sign) }.buttonStyle(.bordered).controlSize(.small)
                    Text("until \(Names.date(julianDay: antar.end).formatted(format))").foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading, spacing: 1) {
                ForEach(periods) { maha in
                    HStack(spacing: 6) {
                        Button { if open.contains(maha.id) { open.remove(maha.id) } else { open.insert(maha.id) } } label: {
                            Image(systemName: open.contains(maha.id) ? "chevron.down" : "chevron.right").frame(width: 12)
                        }
                        .buttonStyle(.plain).accessibilityLabel("Show the sub-periods of \(Names.rashi(maha.sign))")
                        Text("\(Names.rashi(maha.sign)) (\(maha.years ?? 0)y)").frame(width: 200, alignment: .leading)
                        Text("the \(Chart.ordinal(chart.house(ofSign: maha.sign))) house").foregroundStyle(.secondary).frame(width: 110, alignment: .leading)
                        Text("\(Names.date(julianDay: maha.start).formatted(format)) – \(Names.date(julianDay: maha.end).formatted(format))").foregroundStyle(.secondary)
                    }
                    .fontWeight(maha.holds(day) ? .bold : .regular)
                    .padding(.vertical, 1).padding(.horizontal, 4)
                    .contentShape(Rectangle())
                    .onTapGesture { store.pick = .sign(maha.sign); store.go(to: maha.start + 0.001) }
                    .help("Go to the start of this period")
                    if open.contains(maha.id) {
                        ForEach(maha.antar ?? []) { antar in
                            HStack(spacing: 6) {
                                Text(Names.rashi(antar.sign)).frame(width: 170, alignment: .leading)
                                Text("\(Names.date(julianDay: antar.start).formatted(format)) – \(Names.date(julianDay: antar.end).formatted(format))").foregroundStyle(.secondary)
                            }
                            .fontWeight(antar.holds(day) ? .bold : .regular)
                            .padding(.leading, 36)
                            .contentShape(Rectangle())
                            .onTapGesture { store.pick = .sign(antar.sign); store.go(to: antar.start + 0.001) }
                        }
                    }
                }
            }
            .monospacedDigit()
            Text("Read after K.N. Rao's method. In a sign's period the matters of the house it falls in, of the grahas in it and of the signs it aspects come forward.")
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Where the app's rules and wording come from, and how it speaks.
struct SourcesCard: View {
    private func source(_ title: String, _ words: String, _ link: String?) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 6) {
                Text(title).fontWeight(.semibold)
                if let link, let url = URL(string: link) { Link("open", destination: url).font(.callout) }
            }
            Text(words).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How the app speaks").font(.subheadline).fontWeight(.semibold)
            Text(Lore.voice).fixedSize(horizontal: false, vertical: true)
            Text("Where the positions come from").font(.subheadline).fontWeight(.semibold).padding(.top, 2)
            source(Lore.sources[0].title, Lore.sources[0].words, Lore.sources[0].link)
            Text("Where the rules come from").font(.subheadline).fontWeight(.semibold).padding(.top, 2)
            ForEach(Array(Lore.sources.dropFirst()), id: \.title) { source($0.title, $0.words, $0.link) }
            Text(Lore.schools)
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
