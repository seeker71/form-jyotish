import SwiftUI

/// Saturn's major passages over a life, dated, under what they are counted from. From the Moon: Sade Sati, Ashtama
/// Shani and Kantaka Shani (the 4th, 7th and 10th) on the testing side, and the 3rd, 6th and 11th on the supportive
/// side. From the lagna: Saturn over the lagna and Kantaka Shani in the 4th, 7th and 10th. And Saturn's own cycle:
/// the return and half return, and Saturn over the birth Sun. Saturn in the 3rd, 6th and 11th from the Moon on the supportive side.
/// Saturn's sign changes do not depend on the chart, only on the ayanamsa, so they are read once from the
/// engine (ShaniTable) and each chart only counts houses from its own Moon.
enum Shani {
    struct Stay { var sign: Int; var start: Double; var end: Double }
    struct Phase: Identifiable { var name: String; var sign: Int; var start: Double; var end: Double; var id: String { "\(name)\(start)" } }
    struct Passage: Identifiable {
        var key: String
        var title: String
        var challenging: Bool
        /// what the passage is counted from: "moon", "lagna", or "cycle" for Saturn's own cycle and the birth Sun
        var basis: String
        var start: Double
        var end: Double
        var phases: [Phase]
        var words: String
        var id: String { "\(key)\(start)" }
        func holds(_ jd: Double) -> Bool { start <= jd && jd < end }
    }

    /// Saturn's stays in each sign, in order, under an ayanamsa
    static func stays(ayanamsa: String) -> [Stay] {
        let flat = ShaniTable.ingresses[ayanamsa] ?? ShaniTable.ingresses["lahiri"] ?? []
        let entries = stride(from: 0, to: flat.count - 1, by: 2).map { (jd: flat[$0], sign: Int(flat[$0 + 1])) }
        return entries.indices.dropLast().map { Stay(sign: entries[$0].sign, start: entries[$0].jd, end: entries[$0 + 1].jd) }
    }

    private static func kind(house: Int) -> (key: String, title: String, challenging: Bool)? {
        switch house {
        case 12, 1, 2: return ("sade", "Sade Sati", true)
        case 8: return ("ashtama", "Ashtama Shani", true)
        case 4: return ("ardha", "Kantaka Shani in the 4th from the Moon (Ardhashtama)", true)
        case 7: return ("kantaka7", "Kantaka Shani in the 7th from the Moon", true)
        case 10: return ("kantaka10", "Kantaka Shani in the 10th from the Moon", true)
        case 3: return ("third", "Saturn in the 3rd from the Moon", false)
        case 6: return ("sixth", "Saturn in the 6th from the Moon", false)
        case 11: return ("eleventh", "Saturn in the 11th from the Moon", false)
        default: return nil
        }
    }
    private static func lagnaKind(house: Int) -> (key: String, title: String)? {
        switch house {
        case 1: return ("lagna", "Saturn over the lagna")
        case 4: return ("lkantaka4", "Kantaka Shani in the 4th from the lagna")
        case 7: return ("lkantaka7", "Kantaka Shani in the 7th from the lagna")
        case 10: return ("lkantaka10", "Kantaka Shani in the 10th from the lagna")
        default: return nil
        }
    }
    /// what Saturn's place is called, counted from the Moon and from the lagna
    static func moonName(_ house: Int) -> String? {
        [12: "Sade Sati, rising phase", 1: "Sade Sati, peak phase", 2: "Sade Sati, setting phase", 8: "Ashtama Shani",
         4: "Kantaka Shani (Ardhashtama)", 7: "Kantaka Shani", 10: "Kantaka Shani"][house]
    }
    static func lagnaName(_ house: Int) -> String? { [1: "Saturn over the lagna", 4: "Kantaka Shani", 7: "Kantaka Shani", 10: "Kantaka Shani"][house] }

    /// the three ways the passages are counted, in the order they are read, with what each speaks of
    static let bases: [(key: String, title: String, about: String)] = [
        ("lagna", "Counted from the lagna", "The count Light on Life prefers, read first. It speaks of the body, the circumstances and the events of the houses Saturn crosses: what visibly happens."),
        ("moon", "Counted from the Moon", "The traditional gochara count, read second. It speaks of the mind and the feelings: how the passage is lived and felt from the inside. Where it agrees with the lagna count, the passage weighs more."),
        ("cycle", "Saturn's own cycle and the birth Sun", "Counted from where Saturn and the Sun stood at birth: the great turning points of Saturn's 29 and a half year round, and Saturn's crossing of the Sun."),
    ]

    private static func phaseName(key: String, house: Int) -> String {
        guard key == "sade" else { return "" }
        return house == 12 ? "Rising phase, 12th from the Moon" : house == 1 ? "Peak phase, over the Moon" : "Setting phase, 2nd from the Moon"
    }

    static let words: [String: String] = [
        "sade": "Saturn's seven and a half years around the Moon: it crosses the sign before your Moon, the Moon's own sign and the sign after it. This is a long season of pressure on the mind and of growing up. Life is simplified, responsibilities grow and some things end. The middle phase is felt most personally. What is built patiently in these years lasts.",
        "ashtama": "Saturn in the 8th sign from your Moon, for about two and a half years. Energy runs lower, results are slow, and things you thought settled ask to be rebuilt. Take care with health, shared money and risk. It is a time for endurance and simplicity, and it is hard on anyone who passes through it.",
        "ardha": "Saturn in the 4th sign from your Moon, called \"half of the eighth\" because it is a milder cousin of Ashtama Shani. Pressure falls on home, property, family and peace of mind. Moves, repairs and worry about a parent are common. Protect your rest.",
        "kantaka7": "Saturn in the 7th sign from your Moon, directly opposite it. Kantaka means thorn: progress is possible but pricks along the way. Partnerships, marriage and dealings with others are tested, and travel and tiredness increase. Patience with other people is the remedy.",
        "kantaka10": "Saturn in the 10th sign from your Moon. Kantaka means thorn: work is heavy and your standing is tested. Changes of role, demanding superiors and a sense of effort without reward are typical. Do the job well and stay out of power struggles; the record you build here counts later.",
        "half": "Saturn stands opposite the sign it held when you were born, halfway round its 29 and a half year circle, at about 14 to 15 and again at about 44. Saturn looks straight at its own birth place: what was begun at the last return, or in childhood, is weighed and pressed to mature. Choices about direction, duty and commitment come to a head, and a steady effort now sets up the next return.",
        "lagna": "Saturn crosses the sign of your lagna, the rising sign, for about two and a half years. It falls on the body and the self: energy is lower, health and appearance ask for care, and you are seen as more serious. Many people take on a heavier role or start again on a firmer footing. Some read this, with the signs either side, as a Sade Sati counted from the lagna.",
        "sun": "Saturn crosses the sign of your birth Sun, for about two and a half years. Saturn and the Sun are old adversaries: authority, recognition and the father are tested, and confidence can run low. Bosses and officials are slow to give, so earn standing through patient, honest work. Care for the heart, the bones and the eyes.",
        "lkantaka4": "Saturn in the 4th sign from your lagna, a kendra, which is why it counts as a thorn. It works on the home, property, vehicles, the mother and inner peace: moves, repairs and family duties are typical, and home life feels heavier. Build slowly and keep the household simple.",
        "lkantaka7": "Saturn in the 7th sign from your lagna, looking straight back at it. It works on marriage, partnerships, contracts and dealings with the public: a partner may carry more weight or be away, and agreements take longer. Commitments made with care now are durable.",
        "lkantaka10": "Saturn in the 10th sign from your lagna, at the top of the chart. It works on career, reputation and authority: the workload rises, responsibility is handed over, and standing is earned the slow way. It can bring a real rise, late and well-founded, after steady work.",
        "return": "Saturn comes back to the sign it held when you were born, about every 29 and a half years. It is a time of reckoning: what does not truly fit is dropped, and commitments made now tend to hold for decades. It feels heavy while it happens, and it is one of the great turning points of adult life.",
        "third": "Saturn in the 3rd sign from your Moon, one of its three good places. Courage and persistence pay: obstacles give way, efforts succeed and you get your message across. It usually arrives as the relief after Sade Sati.",
        "sixth": "Saturn in the 6th sign from your Moon, one of its three good places. You outlast rivals, clear debts and recover from illness. Disciplined daily work is rewarded.",
        "eleventh": "Saturn in the 11th sign from your Moon, the best place it can hold. Long effort turns into income and recognition, and hopes held for years come within reach. It is a time to ask for what you have earned.",
    ]

    private static func dignity(_ sign: Int) -> String? {
        sign == 6 ? "Saturn is exalted in Tula (Libra), which steadies it" : sign == 0 ? "Saturn is debilitated in Mesha (Aries), which makes it harder to handle"
            : sign == 9 || sign == 10 ? "Saturn is in its own sign, \(Names.rashi(sign)), which makes it fair" : nil
    }
    /// what Saturn's own dignity in the signs of a passage adds: a strong Saturn tests fairly and gives fully, a fallen one does neither
    static func note(_ passage: Passage) -> String? {
        let found = Array(Set(passage.phases.map(\.sign))).sorted().compactMap(dignity)
        guard !found.isEmpty else { return nil }
        return found.joined(separator: "; ") + (passage.challenging ? "." : ": \(found.contains { $0.contains("debilitated") } ? "the support comes after more effort" : "the support is dependable").")
    }

    /// Every major passage in a span, oldest first. A stay Saturn steps out of for a few months of retrograde
    /// motion and then resumes is one passage, not two.
    static func passages(natal: Chart, from: Double? = nil, to: Double? = nil) -> [Passage] {
        guard let moon = natal.graha("Mo") else { return [] }
        let open = from ?? natal.jd, close = to ?? natal.jd + 36525
        let stays = stays(ayanamsa: natal.ayanamsa_mode).filter { $0.end > natal.jd }
        var found: [Passage] = []
        let add = { (key: String, title: String, challenging: Bool, basis: String, name: String, stay: Stay) in
            let start = max(stay.start, natal.jd)
            if let at = found.lastIndex(where: { $0.key == key }), start - found[at].end < 320 {
                found[at].end = stay.end
                if let phase = found[at].phases.firstIndex(where: { $0.sign == stay.sign }) { found[at].phases[phase].end = stay.end }
                else { found[at].phases.append(Phase(name: name, sign: stay.sign, start: start, end: stay.end)) }
            } else {
                found.append(Passage(key: key, title: title, challenging: challenging, basis: basis, start: start, end: stay.end,
                                     phases: [Phase(name: name, sign: stay.sign, start: start, end: stay.end)], words: words[key] ?? ""))
            }
        }
        for stay in stays {
            let house = (stay.sign - moon.sign + 12) % 12 + 1
            if let kind = kind(house: house) { add(kind.key, kind.title, kind.challenging, "moon", phaseName(key: kind.key, house: house), stay) }
            // a stay Saturn was already in at birth is a birth placement, not a crossing
            if stay.start > natal.jd, let kind = lagnaKind(house: (stay.sign - natal.asc.sign + 12) % 12 + 1) { add(kind.key, kind.title, true, "lagna", "", stay) }
            // the stay Saturn was born into is the birth placement itself, not a return
            if let saturn = natal.graha("Sa"), stay.sign == saturn.sign, stay.start > natal.jd + 3650 { add("return", "Saturn return", true, "cycle", "", stay) }
            if let saturn = natal.graha("Sa"), stay.sign == (saturn.sign + 6) % 12 { add("half", "Saturn half return, opposite its birth place", true, "cycle", "", stay) }
            if stay.start > natal.jd, let sun = natal.graha("Su"), stay.sign == sun.sign { add("sun", "Saturn over the birth Sun", true, "cycle", "", stay) }
        }
        for at in found.indices where found[at].key == "sade" { found[at].words += " " + sadeConditions(natal, found[at]) }
        return found.filter { $0.end > open && $0.start < close }.sorted { $0.start < $1.start }
    }

    /// What Light on Life adds to Sade Sati for this chart: it needs confluence with the dashas and bhuktis to act,
    /// the Moon's rashi and condition can intensify it, a Saturn that promises good modifies it, and a Moon in the
    /// 12th, 1st or 2nd from the lagna makes the two kinds of Sade Sati overlap.
    static func sadeConditions(_ natal: Chart, _ passage: Passage) -> String {
        var lines = ["Light on Life: Sade Sati does not act alone. Confluence must activate it, with the dashas, bhuktis and other transits supporting it."]
        var seen: [String] = [], keyed: [String] = []
        for day in stride(from: passage.start, to: passage.end, by: 20) {
            let running = Vimshottari.running(at: day, in: natal.dasha, depth: 2)
            guard running.count == 2 else { continue }
            let name = running.map { Names.lords[$0.lord] ?? $0.lord }.joined(separator: "–")
            if !seen.contains(name) { seen.append(name); if running.contains(where: { ["Sa", "Mo"].contains($0.lord) }) { keyed.append(name) } }
        }
        if !keyed.isEmpty { lines.append("Periods of Saturn or the Moon run in these years (\(keyed.joined(separator: ", "))), which gives it the support to act.") }
        else if !seen.isEmpty { lines.append("No period of Saturn or the Moon runs in these years (\(seen.joined(separator: ", "))), so it acts only as far as those periods support it.") }
        if let moon = natal.graha("Mo") {
            let why = moon.sign == 7 ? "the Moon is debilitated in Vrishchika" : moon.sign == 0 ? "the Moon is in Mesha, the sign of Saturn's debilitation"
                : [3, 4].contains(moon.sign) ? "the Moon is in \(Names.rashi(moon.sign)), a sign owned by Saturn's enemy" : nil
            if let why { lines.append("Here \(why), which tends to intensify it.") }
            if [11, 0, 1].contains((moon.sign - natal.asc.sign + 12) % 12) { lines.append("The Moon is in the 12th, 1st or 2nd from the lagna, so the Sade Sati counted from the lagna overlaps it and the difficulties compound.") }
        }
        if let saturn = natal.graha("Sa"), [6, 9, 10].contains(saturn.sign) { lines.append("Saturn at birth is in its own or exalted sign; where Saturn promises good results, the hard results are sometimes greatly modified.") }
        return lines.joined(separator: " ")
    }

    static func month(_ jd: Double, zone: TimeZone = .current) -> String {
        let format = DateFormatter(); format.dateFormat = "MMM yyyy"; format.timeZone = zone
        return format.string(from: Names.date(julianDay: jd))
    }
    static func span(_ start: Double, _ end: Double) -> String { "\(month(start)) to \(month(end))" }
    /// where a passage stands against a moment: running, ahead or behind
    static func standing(_ passage: Passage, at jd: Double) -> String {
        let years = { (days: Double) -> String in
            let months = Int((days / 30.44).rounded())
            return months < 18 ? "\(max(1, months)) month\(months == 1 ? "" : "s")" : String(format: "%.0f years", days / 365.25)
        }
        if passage.holds(jd) { return "Running now, \(years(passage.end - jd)) to go" }
        return passage.start > jd ? "Begins in \(years(passage.start - jd))" : "Ended \(years(jd - passage.end)) ago"
    }
    static let method = "Counted first from the lagna, as Light on Life prefers, for what happens outwardly, and then from the sign of the Moon at birth, the traditional count, for how it is felt. Saturn takes about two and a half years to cross a sign and 29 and a half to circle the zodiac. It gives its good in the 3rd, 6th and 11th from the Moon and tests in the 12th, 1st and 2nd (Sade Sati), the 8th (Ashtama Shani) and the 4th, 7th and 10th (Kantaka Shani, the 4th also called Ardhashtama); the 5th and 9th are neutral and are not listed. The thorny places are also counted from the lagna, the 1st, 4th, 7th and 10th from it, for what happens outwardly. Saturn also tests when it returns to its birth sign or stands opposite it (the half return), and when it crosses the sign of the birth Sun. Every passage acts within what the running dasha allows, and a strong Moon and Saturn at birth carry the testing ones more easily."
}

/// Saturn's major passages against this chart, under two headlines, with the one running now marked.
struct ShaniCard: View {
    @EnvironmentObject var store: Store
    let natal: Chart
    @State private var wholeLife = false

    private func rows(_ passages: [Shani.Passage], now: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if passages.isEmpty { Text("None in this span.").foregroundStyle(.secondary) }
            ForEach(passages) { passage in
                let running = passage.holds(now)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(passage.title).fontWeight(.semibold)
                        Text(Shani.span(passage.start, passage.end)).monospacedDigit()
                        Text(Shani.standing(passage, at: now)).font(.footnote).fontWeight(running ? .semibold : .regular)
                            .foregroundStyle(running ? (passage.challenging ? Ink.ochre : Ink.jade) : Color.secondary)
                    }
                    if passage.phases.count > 1 || passage.key == "sade" {
                        ForEach(passage.phases) { phase in
                            Text("· \(phase.name.isEmpty ? "In" : phase.name + ", in") \(Names.rashi(phase.sign)): \(Shani.span(phase.start, phase.end))")
                                .font(.footnote).foregroundStyle(phase.start <= now && now < phase.end ? .primary : .secondary)
                        }
                    }
                    Text(passage.words + (Shani.note(passage).map { " " + $0 } ?? "")).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                .padding(8).frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 6).fill((passage.challenging ? Ink.ochre : Ink.jade).opacity(running ? 0.14 : 0.04)))
                .contentShape(Rectangle())
                .onTapGesture { store.pick = .graha("Sa"); store.go(to: max(passage.start, natal.jd) + 1) }
                .help("Go to the start of this passage")
            }
        }
    }

    var body: some View {
        let now = store.viewDay ?? natal.jd
        let all = wholeLife ? Shani.passages(natal: natal) : Shani.passages(natal: natal, from: now, to: now + 5 * 365.25)
        VStack(alignment: .leading, spacing: 12) {
            Picker("Span", selection: $wholeLife) { Text("Now and the next 5 years").tag(false); Text("Whole life").tag(true) }
                .pickerStyle(.segmented).labelsHidden().frame(width: 360)
                .help("Passages running at the time bar's moment or beginning in the five years after it, or from birth to the age of 100")
            ForEach(Shani.bases, id: \.key) { basis in
                let mine = all.filter { $0.basis == basis.key }
                VStack(alignment: .leading, spacing: 8) {
                    Text(basis.title).font(Ink.serif(19, .semibold)).foregroundStyle(Ink.gold)
                    Text(basis.about).font(.callout).italic().fixedSize(horizontal: false, vertical: true)
                    Text("Challenging Placements and Timing").fontWeight(.semibold).foregroundStyle(Ink.ochre).padding(.top, 2)
                    rows(mine.filter(\.challenging), now: now)
                    if basis.key == "moon" {
                        Text("Supportive Placements and Timing").fontWeight(.semibold).foregroundStyle(Ink.jade).padding(.top, 4)
                        rows(mine.filter { !$0.challenging }, now: now)
                    }
                }
                .padding(.top, basis.key == "moon" ? 0 : 8)
                if basis.key != "cycle" { Rectangle().fill(Ink.champagne).frame(height: 1).padding(.top, 6) }
            }
            Text(Shani.method).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 760, alignment: .leading)
    }
}

extension Report {
    /// Saturn's passages running at the report's moment or beginning in the five years after it, under the two headlines
    var shaniPages: [(Int) -> AnyView] {
        let now = transit?.jd ?? (Date().timeIntervalSince1970 / 86400 + 2440587.5)
        let all = Shani.passages(natal: chart, from: now, to: now + 5 * 365.25)
        guard !all.isEmpty else { return [] }
        let block = { (passage: Shani.Passage) -> AnyView in
            AnyView(VStack(alignment: .leading, spacing: 2) {
                (Text(passage.title).bold() + Text("   \(Shani.span(passage.start, passage.end))") + Text("   \(Shani.standing(passage, at: now))").italic())
                    .font(Ink.times(11)).fixedSize(horizontal: false, vertical: true)
                if passage.phases.count > 1 || passage.key == "sade" {
                    ForEach(passage.phases) { phase in
                        Text("· \(phase.name.isEmpty ? "In" : phase.name + ", in") \(Names.rashi(phase.sign)): \(Shani.span(phase.start, phase.end))").font(Ink.times(10))
                    }
                }
                self.prose(passage.words + (Shani.note(passage).map { " " + $0 } ?? ""))
            })
        }
        var pieces = [Piece(gap: 0, view: AnyView(Text("Saturn's major passages over this chart from \(Shani.month(now)) to \(Shani.month(now + 5 * 365.25)), counted from the birth Moon in \(Names.rashi(moonSign)), from the lagna in \(Names.rashi(chart.asc.sign)), and from Saturn's and the Sun's own birth places.").font(Ink.times(10.2)).italic().fixedSize(horizontal: false, vertical: true)))]
        for basis in Shani.bases {
            let mine = all.filter { $0.basis == basis.key }
            let challenging = mine.filter(\.challenging), supportive = mine.filter { !$0.challenging }
            if challenging.isEmpty && supportive.isEmpty { continue }
            let lead = { (group: String) in Piece(group: group, gap: 9, view: AnyView(Text(basis.about).font(Ink.times(10)).italic().fixedSize(horizontal: false, vertical: true))) }
            let one = challenging.isEmpty ? "\(basis.title): supportive" : "\(basis.title): challenging"
            pieces.append(lead(one))
            pieces += challenging.map { Piece(group: "\(basis.title): challenging", gap: 9, view: block($0)) }
            pieces += supportive.map { Piece(group: "\(basis.title): supportive", gap: 9, view: block($0)) }
        }
        pieces.append(Piece(gap: 14, view: AnyView(Text(Shani.method).font(Ink.times(9.8)).italic().fixedSize(horizontal: false, vertical: true))))
        return flow(header: "Saturn", title: "Saturn's Major Passages", pieces: pieces)
    }
}
