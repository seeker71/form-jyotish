import SwiftUI

/// Transits read against the birth chart, as Light on Life gives them from Phaladipika: the period lords by the
/// sign they pass, measured against their strength at birth; Jupiter and Saturn by the houses they touch; and,
/// for those who count from the Moon, the favourable places with their vedha and the third of a sign where each
/// graha gives.
struct GocharaRow: Identifiable {
    let id: String
    let fromMoon: Int
    let favourable: Bool
    /// the place from the Moon that would cancel a favourable passage, and the grahas standing there now
    let vedhaPlace: Int?
    let vedhaBy: [String]
    /// whether the graha is in the third of the sign where it gives
    let giving: Bool
    let third: String
    /// Jupiter over the Moon: warm and visible, with the classical caution against overreach
    var mixed = false
    /// how the graha stands in the sign it passes: 1 exalted, own or a friend's; -1 debilitated or an enemy's; 0 neutral
    var footing = 0
    /// the same passage counted from the birth lagna, and for the slow grahas whether that place is good (1), hard (-1) or neutral (0)
    var fromLagna = 0
    var lagnaTone: Int? = nil
    /// the slow grahas, whose passages last long enough to be read from both counts
    var slow: Bool { ["Ju", "Sa", "Ra", "Ke"].contains(id) }
    /// the reading from the Moon, as one word
    var place: String { mixed ? "mixed" : favourable ? "favourable" : "asks more" }
}

extension Lore {
    /// favourable places counted from the Moon, each with the place whose occupation cancels it (vedha)
    static let gochara: [String: [Int: Int]] = [
        "Su": [3: 9, 6: 12, 10: 4, 11: 5],
        "Mo": [1: 5, 3: 9, 6: 12, 7: 2, 10: 4, 11: 8],
        "Ma": [3: 12, 6: 9, 11: 5],
        "Me": [2: 5, 4: 3, 6: 9, 8: 1, 10: 8, 11: 12],
        "Ju": [2: 12, 5: 4, 7: 3, 9: 10, 11: 8],
        "Ve": [1: 8, 2: 7, 3: 1, 4: 10, 5: 9, 8: 5, 9: 11, 11: 6, 12: 3],
        "Sa": [3: 12, 6: 9, 11: 5], "Ra": [3: 12, 6: 9, 11: 5], "Ke": [3: 12, 6: 9, 11: 5],
    ]
    /// father and son do not cancel each other: the Sun and Saturn, the Moon and Mercury
    static let vedhaExempt: [String: String] = ["Su": "Sa", "Sa": "Su", "Mo": "Me", "Me": "Mo", "Ra": "Ke", "Ke": "Ra"]
    /// how a graha stands in a sign by nature: 1 exalted, in its own sign or a friend's; -1 debilitated or an enemy's; 0 neutral
    static func footing(_ code: String, sign: Int) -> Int {
        if Varsha.debilitated(code, sign: sign) { return -1 }
        let lord = Chart.signLords[sign]
        if exalted[code] == sign || lord == code { return 1 }
        return natural[code]?[lord] ?? 0
    }
    static func footingWords(_ code: String, sign: Int) -> String? {
        if exalted[code] == sign { return "exalted in \(Names.rashi(sign))" }
        if Varsha.debilitated(code, sign: sign) { return "debilitated in \(Names.rashi(sign))" }
        if Chart.signLords[sign] == code { return "in its own sign, \(Names.rashi(sign))" }
        let host = natural[code]?[Chart.signLords[sign]] ?? 0
        return host > 0 ? "in a friend's sign, \(Names.rashi(sign))" : host < 0 ? "in an enemy's sign, \(Names.rashi(sign))" : nil
    }
    static let gocharaMethod = "Light on Life prefers the count from the lagna, read first above; the gochara count below is from the birth Moon. Jupiter over the Moon itself is read as mixed: warmth and visibility, with the classical caution against overreach and expense. Each graha is also weighed by the sign it passes: exalted, own or a friend's sign helps it, an enemy's or debilitation strains it. For Jupiter, Saturn, Rahu and Ketu the place counted from the lagna is set beside the count from the Moon: the Moon shows how a passage is felt, the lagna what it does in outer life. A graha in a favourable place gives its good unless another graha stands in that place's vedha, which cancels it; the Sun and Saturn do not cancel each other, nor the Moon and Mercury; Rahu and Ketu, always opposite, are not counted against each other. The Sun and Mars give in the first third of a sign, Jupiter and Venus in the middle third, the Moon and Saturn in the last, Mercury and the nodes throughout (Phaladipika 26). Light on Life counts transits from the lagna first and gives this as the second way."
}

extension Chart {
    private func called(_ code: String) -> String { Names.lords[code] ?? code }

    /// each graha's passage counted from this chart's Moon
    func gochara(sky: Chart) -> [GocharaRow] {
        guard let moon = graha("Mo") else { return [] }
        return sky.grahas.map { g in
            let from = (g.sign - moon.sign + 12) % 12 + 1, vedha = Lore.gochara[g.id]?[from]
            let blockers = vedha.map { place in sky.grahas.filter { $0.id != g.id && $0.id != Lore.vedhaExempt[g.id] && ($0.sign - moon.sign + 12) % 12 + 1 == place }.map(\.id) } ?? []
            let part = g.deg < 10 ? 0 : g.deg < 20 ? 1 : 2
            let wanted: Int? = ["Su", "Ma"].contains(g.id) ? 0 : ["Ju", "Ve"].contains(g.id) ? 1 : ["Mo", "Sa"].contains(g.id) ? 2 : nil
            let third = wanted.map { ["first third", "middle third", "last third"][$0] } ?? "throughout"
            var row = GocharaRow(id: g.id, fromMoon: from, favourable: vedha != nil, vedhaPlace: vedha, vedhaBy: blockers, giving: wanted == nil || wanted == part, third: third)
            row.mixed = g.id == "Ju" && from == 1
            row.footing = ["Ra", "Ke"].contains(g.id) ? 0 : Lore.footing(g.id, sign: g.sign)
            row.fromLagna = house(ofSign: g.sign)
            if row.slow { row.lagnaTone = Varsha.lagnaTone(g.id, house: row.fromLagna) }
            return row
        }
    }

    /// one row of the count from the Moon, as a sentence
    func gocharaWords(_ row: GocharaRow, sky: Chart? = nil) -> String {
        var text = "\(["Su", "Mo"].contains(row.id) ? "The " : "")\(called(row.id)) passes the \(Chart.ordinal(row.fromMoon)) from the Moon, "
        if row.mixed {
            text += "a mixed place: it brings warmth, confidence and visibility, with the classical caution against taking on too much and against expense"
            if row.footing != 0 { text += row.footing > 0 ? ", and its sign lets the generous side lead" : ", and its sign gives the caution real weight" }
        } else if let place = row.vedhaPlace {
            text += row.vedhaBy.isEmpty ? "a favourable place, and nothing stands in its vedha (the \(Chart.ordinal(place)))"
                                        : "a favourable place, cancelled for now by \(row.vedhaBy.map(called).joined(separator: " and ")) in its vedha (the \(Chart.ordinal(place)))"
        } else { text += "a place that asks more" }
        text += row.third == "throughout" ? "; it gives throughout the sign." : "; it gives in the \(row.third) of a sign, \(row.giving ? "where it is now" : "which it is not in now")."
        if let sign = sky?.graha(row.id)?.sign, !["Ra", "Ke"].contains(row.id), let words = Lore.footingWords(row.id, sign: sign) {
            let helps = row.mixed || row.favourable
            text += " It is \(words), " + (row.footing > 0 ? (helps ? "so it gives readily." : "which takes some of the edge off.") : row.footing < 0 ? (helps ? "so its good comes with friction." : "so the strain is felt more.") : "which neither helps nor hinders it.")
        }
        return text
    }

    /// one graha counted from the lagna: the house it passes, and for the slow grahas whether that is a good place
    func lagnaWords(_ row: GocharaRow) -> String {
        let topic = Varsha.topics[row.fromLagna - 1].replacingOccurrences(of: "you yourself: ", with: "")
        var text = "\(["Su", "Mo"].contains(row.id) ? "The " : "")\(called(row.id)) passes the \(Chart.ordinal(row.fromLagna)) house from the lagna: \(topic)"
        if let tone = row.lagnaTone { text += tone > 0 ? ", a good place for it" : tone < 0 ? ", a hard place for it" : ", a neutral place for it" }
        if row.id == "Sa", let name = Shani.lagnaName(row.fromLagna) { text += " (\(name))" }
        return text + "."
    }

    /// A slow graha's passage read twice and kept apart: from the lagna, for what it does in outer life, and
    /// from the Moon, for how it is felt; then whether the two counts agree.
    struct TwoCounts: Hashable { var lagna: String; var moon: String; var together: String? }
    func twoCounts(_ code: String, sky: Chart) -> TwoCounts? {
        guard let g = sky.graha(code), let moon = graha("Mo") else { return nil }
        let fromLagna = house(ofSign: g.sign), fromMoon = (g.sign - moon.sign + 12) % 12 + 1
        let lagnaTone = Varsha.lagnaTone(code, house: fromLagna)
        let moonTone = code == "Ju" && fromMoon == 1 ? 0 : Varsha.transitHelps(code, fromMoon: fromMoon) ? 1 : -1
        let topic = { (h: Int) in Varsha.topics[h - 1].replacingOccurrences(of: "you yourself: ", with: "") }
        let tone = { (t: Int) in t > 0 ? "a good place for it" : t < 0 ? "a hard place for it" : "a mixed place for it" }
        var lagna = "the \(Chart.ordinal(fromLagna)) house, \(topic(fromLagna)): \(tone(lagnaTone))"
        var moonText = code == "Ju" && fromMoon == 1 ? "over the Moon itself, \(tone(0))" : "the \(Chart.ordinal(fromMoon)) from the Moon: \(tone(moonTone))"
        if code == "Sa" {
            if let name = Shani.lagnaName(fromLagna) { lagna += fromLagna == 10 ? ". This is \(name): the work is heavy, but the 10th is also a house where Saturn grows, so the effort builds" : ". This is \(name)" }
            if let name = Shani.moonName(fromMoon) { moonText += ". This is \(name)" }
        }
        if code == "Ju" { if fromMoon == 1 { moonText += ". This is Janma Guru" } else if fromMoon == 8 { moonText += ". This is Ashtama Guru" } }
        let together: String? = moonTone == 0 || lagnaTone == 0 ? nil
            : moonTone == lagnaTone ? (moonTone > 0 ? "The two counts agree: the support is both felt and seen." : "The two counts agree: the strain is both felt and seen, so keep expectations modest.")
            : moonTone > 0 ? "The two counts disagree: the support is felt inwardly more than it shows in events."
            : "The two counts disagree: events can go well while the mind feels the strain, so read it as mixed."
        return TwoCounts(lagna: lagna.prefix(1).uppercased() + lagna.dropFirst() + ".", moon: moonText.prefix(1).uppercased() + moonText.dropFirst() + ".", together: together)
    }

    /// a period lord in transit: by the sign it passes, against its strength at birth (Phaladipika 20, as Light on Life reads it)
    func periodLordPassing(_ code: String, role: String, sky: Chart) -> String? {
        guard !["Ra", "Ke"].contains(code), let now = sky.graha(code), let natal = graha(code) else { return nil }
        let house = Chart.ordinal(self.house(ofSign: now.sign)), status = now.status ?? ""
        var text = "\(called(code)), lord of the \(role), is passing through \(Names.rashi(now.sign)), the \(house) house from the lagna."
        let hard = ["Debil.", "Enemy", "Grt.En."].contains(status) || now.combust == true
        let good = ["Exalt.", "Own", "Grt.Fr.", "Friend"].contains(status) || (now.retro && !["Su", "Mo"].contains(code))
        if hard { text += " It is \(sky.weakness(now) ?? "under strain") there: a period lord so placed in transit is read as a stretch that asks more in the matters of the \(house) house." }
        else if good {
            let how = status == "Exalt." ? "exalted" : status == "Own" ? "in its own sign" : ["Grt.Fr.", "Friend"].contains(status) ? "in a friend's sign" : "retrograde"
            text += " It is \(how) there, which is read as bringing the \(house) house forward"
            text += weakness(natal).map { "; the verse adds that the graha be strong at birth as well, and at birth it is \($0), so the help comes in smaller measure." } ?? ", the more so as it is not weakened at birth."
        }
        if now.sign == natal.sign { text += " It is passing over its own place in the birth chart, which is read as waking what it promises there." }
        return text
    }

    /// Jupiter or Saturn in transit: the house it passes and the houses it aspects from there
    func slowPassing(_ code: String, sky: Chart) -> String? {
        guard code == "Ju" || code == "Sa", let g = sky.graha(code) else { return nil }
        let reached = (code == "Ju" ? [5, 7, 9] : [3, 7, 10]).map { Chart.ordinal(house(ofSign: (g.sign + $0 - 1) % 12)) }
        let natal = graha(code).flatMap { weakness($0) }
        return "\(called(code)) is passing through \(Names.rashi(g.sign))\(g.retro ? ", retrograde" : ""), the \(Chart.ordinal(house(ofSign: g.sign))) house from the lagna, and from there aspects the \(reached[0]), \(reached[1]) and \(reached[2]). \(code == "Ju" ? "Jupiter's passage is read as easing the houses it touches" : "Saturn's passage is read as asking for work and patience in the houses it touches")\(natal.map { ", in the measure of its place at birth, where it is \($0)" } ?? "")."
            + (Lore.footingWords(code, sign: g.sign).map { " It is \($0), for this passage, " + (Lore.footing(code, sign: g.sign) > 0 ? "which helps it." : "which strains it.") } ?? "")
    }
}

/// The passage of each graha counted from the birth Moon, with vedha and the third of the sign where it gives,
/// and beside it, apart, the same graha counted from the lagna.
struct GocharaCard: View {
    @EnvironmentObject var store: Store
    let natal: Chart

    private func band(_ title: String) -> some View {
        Text(title).font(Ink.serif(15, .semibold)).foregroundStyle(Ink.gold).padding(.bottom, 3)
            .frame(maxWidth: .infinity, alignment: .leading).overlay(alignment: .bottom) { Rectangle().fill(Ink.champagne).frame(height: 1) }
    }
    private func header(_ heads: [(String, CGFloat)]) -> some View {
        HStack(spacing: 0) { ForEach(heads, id: \.0) { Text($0.0).font(.caption).foregroundStyle(.secondary).frame(width: $0.1, alignment: .leading) } }
    }
    private func lagnaPlace(_ row: GocharaRow) -> String {
        let named = row.id == "Sa" ? Shani.lagnaName(row.fromLagna).map { " · \($0)" } ?? "" : ""
        return (row.lagnaTone.map { $0 > 0 ? "good" : $0 < 0 ? "hard" : "neutral" } ?? "—") + named
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let sky = store.sky {
                let rows = natal.gochara(sky: sky)
                let tone = { (t: Int?) -> AnyShapeStyle in t.map { $0 > 0 ? AnyShapeStyle(Ink.jade) : $0 < 0 ? AnyShapeStyle(Ink.ochre) : AnyShapeStyle(.secondary) } ?? AnyShapeStyle(.secondary) }
                // the two counts, one table each, the lagna first, as Light on Life prefers
                band("Counted from the lagna · what happens")
                ScrollView(.horizontal) {
                    VStack(alignment: .leading, spacing: 3) {
                        header([("Graha", 84), ("House", 64), ("Matters", 110), ("Place", 220)])
                        ForEach(rows) { row in
                            HStack(spacing: 0) {
                                Text(Names.lords[row.id] ?? row.id).fontWeight(.medium).foregroundStyle(Tint.graha(row.id)).frame(width: 84, alignment: .leading)
                                Text(Chart.ordinal(row.fromLagna)).frame(width: 64, alignment: .leading)
                                Text(Lore.houseNames[row.fromLagna - 1]).frame(width: 110, alignment: .leading)
                                Text(lagnaPlace(row)).foregroundStyle(tone(row.lagnaTone)).frame(width: 220, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { store.pick = .graha(row.id) }
                            .help(natal.lagnaWords(row))
                        }
                    }
                    .monospacedDigit()
                }
                band("Counted from the Moon · how it is felt").padding(.top, 8)
                ScrollView(.horizontal) {
                    VStack(alignment: .leading, spacing: 3) {
                        header([("Graha", 84), ("Sign", 76), ("House", 64), ("Place", 96), ("Vedha", 190), ("Gives in", 150)])
                        ForEach(rows) { row in
                            let open = row.favourable && row.vedhaBy.isEmpty
                            HStack(spacing: 0) {
                                Text(Names.lords[row.id] ?? row.id).fontWeight(.medium).foregroundStyle(Tint.graha(row.id)).frame(width: 84, alignment: .leading)
                                Text(["Ra", "Ke"].contains(row.id) ? "" : row.footing > 0 ? "supports" : row.footing < 0 ? "strains" : "neutral")
                                    .foregroundStyle(tone(["Ra", "Ke"].contains(row.id) ? nil : row.footing)).frame(width: 76, alignment: .leading)
                                Text(Chart.ordinal(row.fromMoon)).frame(width: 64, alignment: .leading)
                                Text(row.place).foregroundStyle(row.mixed ? AnyShapeStyle(.primary) : open ? AnyShapeStyle(Ink.jade) : row.favourable ? AnyShapeStyle(.secondary) : AnyShapeStyle(Ink.ochre)).frame(width: 96, alignment: .leading)
                                Text(row.vedhaPlace.map { place in row.vedhaBy.isEmpty ? "\(Chart.ordinal(place)): open" : "\(Chart.ordinal(place)): cancelled by \(row.vedhaBy.joined(separator: " "))" } ?? "").frame(width: 190, alignment: .leading)
                                Text(row.third + (row.third == "throughout" ? "" : row.giving ? " · now" : " · not now")).foregroundStyle(row.giving ? .primary : .secondary).frame(width: 150, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { store.pick = .graha(row.id) }
                            .help(natal.gocharaWords(row, sky: sky))
                        }
                    }
                    .monospacedDigit()
                }
                if store.showHelp { Text(Lore.gocharaMethod).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                Text(Lore.balance).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                HStack {
                    Text("The desk stands at the birth, so there is no later sky to count.").foregroundStyle(.secondary)
                    Button("Go to now") { store.goNow() }.controlSize(.small)
                }
            }
        }
    }
}

extension Report {
    /// The transit page in words: the running period's lords in transit, Jupiter and Saturn, then the count from the lagna and from the Moon.
    func transitReadPage(_ sky: Chart) -> (Int) -> AnyView {
        { number in
            let running = Vimshottari.running(at: sky.jd, in: self.chart.dasha, depth: 2), roles = ["mahadasha", "antardasha"]
            var lords: [String] = []
            for (index, period) in running.enumerated() where index == 0 || period.lord != running[0].lord {
                if let line = self.chart.periodLordPassing(period.lord, role: roles[index], sky: sky) { lords.append(line) }
                else { lords.append("\(Names.lords[period.lord] ?? period.lord), lord of the \(roles[index]), rules no sign; its passage is read through the lord of the sign it passes.") }
            }
            let head = { (words: String) in Text(words).font(Ink.times(12)).bold().foregroundColor(Ink.gold) }
            let prose = { (words: String) in Text(words).font(Ink.times(10.6)).fixedSize(horizontal: false, vertical: true) }
            return self.page(number, title: "Transits Read") {
                self.title("The Transits Read against the Birth Chart", y: 76)
                self.rule(x: 65, y: 95, width: 468)
                VStack(alignment: .leading, spacing: 7) {
                    prose("Transits bring forward what the birth chart and the running period already hold; they do not change its nature. They are read from two places, kept apart below: from the lagna, for what happens in outer life, and from the Moon, for how it is felt. Where the two agree, the reading is firm; where they differ, it is mixed.")
                    head("The lords of the running period")
                    if lords.isEmpty { prose("The day of this report lies outside the 120 years of the Vimshottari cycle, so no period is running.") }
                    ForEach(lords, id: \.self) { prose($0) }
                    head("Jupiter and Saturn, from the lagna and from the Moon").padding(.top, 3)
                    ForEach(["Ju", "Sa"], id: \.self) { code in
                        if let text = self.chart.slowPassing(code, sky: sky) { prose(text) }
                        if let two = self.chart.twoCounts(code, sky: sky) {
                            VStack(alignment: .leading, spacing: 2) {
                                (Text("From the lagna, what happens: ").bold() + Text(two.lagna)).font(Ink.times(10.4)).fixedSize(horizontal: false, vertical: true)
                                (Text("From the Moon, how it is felt: ").bold() + Text(two.moon)).font(Ink.times(10.4)).fixedSize(horizontal: false, vertical: true)
                                if let together = two.together { Text(together).font(Ink.times(10.4)).italic().fixedSize(horizontal: false, vertical: true) }
                            }.padding(.leading, 10)
                        }
                    }
                    head("Every graha counted from the lagna").padding(.top, 3)
                    ForEach(self.chart.gochara(sky: sky)) { row in Text("· " + self.chart.lagnaWords(row)).font(Ink.times(10.2)).fixedSize(horizontal: false, vertical: true) }
                    head("Every graha counted from the Moon (gochara)").padding(.top, 3)
                    ForEach(self.chart.gochara(sky: sky)) { row in Text("· " + self.chart.gocharaWords(row, sky: sky)).font(Ink.times(10.2)).fixedSize(horizontal: false, vertical: true) }
                    Text(Lore.gocharaMethod).font(Ink.times(9.6)).italic().fixedSize(horizontal: false, vertical: true).padding(.top, 3)
                    Text(Lore.balance).font(Ink.times(10)).italic().fixedSize(horizontal: false, vertical: true)
                }
                .fitted(from: 106)
            }
        }
    }
}
