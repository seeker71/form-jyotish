import SwiftUI

/// The Varshaphala read as one thing. A graha's house in the year's chart says where it acts; its condition
/// there (debilitated, combust, at a gandanta degree, low in Pancha-vargiya Bala) says how much it can give, and
/// the second governs the first: a favourable house never earns a favourable reading for a graha that cannot
/// deliver. The year lord, the Muntha's lord and the slow transits over the birth Moon are weighed together
/// before the year is described, and the Tajika yogas between the year's chief grahas say whether what is
/// promised completes.
extension Varsha {
    // MARK: the condition of a graha in the year's chart

    enum Strain: Hashable { case debilitated, combust, gandanta, low }
    enum Lift: Hashable { case exalted, own, strong }

    /// under this in Pancha-vargiya Bala a graha does not carry its promise unaided
    /// the Tajika scale for Pancha-vargiya Bala: under 5 of 20 is weak, 5 to 10 moderate, 10 or more strong
    static let enough = 5.0

    /// the knot between water and fire: the last degree of Karka, Vrischika or Meena, the first of Mesha, Simha or Dhanu
    static func gandanta(sign: Int, deg: Double) -> Bool { ([3, 7, 11].contains(sign) && deg >= 29) || ([0, 4, 8].contains(sign) && deg < 1) }
    static func debilitated(_ code: String, sign: Int) -> Bool { Lore.exalted[code].map { ($0 + 6) % 12 == sign } ?? false }

    /// Rahu and Ketu carry no strength of their own: each gives through the lord of its sign
    func carrier(_ code: String) -> String { Varsha.seven.contains(code) ? code : Chart.signLords[graha(code)?.sign ?? 0] }

    func strains(_ code: String) -> [Strain] {
        guard let g = graha(code) else { return [] }
        var found: [Strain] = []
        let acting = carrier(code)
        if let a = graha(acting) {
            if Varsha.debilitated(acting, sign: a.sign) { found.append(.debilitated) }
            if a.combust == true, acting != "Su" { found.append(.combust) }
        }
        if Varsha.gandanta(sign: g.sign, deg: g.deg) { found.append(.gandanta) }
        if strength(acting) < Varsha.enough { found.append(.low) }
        return found
    }
    func lifts(_ code: String) -> [Lift] {
        let acting = carrier(code)
        guard let a = graha(acting) else { return [] }
        var found: [Lift] = []
        if Lore.exalted[acting] == a.sign { found.append(.exalted) } else if Chart.signLords[a.sign] == acting { found.append(.own) }
        if strength(acting) >= 10 { found.append(.strong) }
        return found
    }

    static func list(_ words: [String]) -> String {
        words.count < 2 ? words.joined() : words.dropLast().joined(separator: ", ") + " and " + (words.last ?? "")
    }
    private func score(_ code: String) -> String { String(format: "%.2f", strength(code)) }

    /// what holds the graha back, as a phrase that follows "is"
    func strainWords(_ code: String) -> String {
        guard let g = graha(code) else { return "" }
        let acting = carrier(code), a = graha(acting) ?? g
        let through = acting == code ? "" : "working through the lord of its sign, \(Varsha.name(acting)), which is "
        var words: [String] = []
        for strain in strains(code) where strain != .gandanta {
            switch strain {
            case .debilitated: words.append("debilitated in \(Names.rashi(a.sign))")
            case .combust: words.append(acting == "Mo" ? "dark, too close to the Sun to give much light" : "combust, hidden in the Sun's light")
            case .low: words.append("weak (\(score(acting)) of 20 in Pancha-vargiya Bala)")
            case .gandanta: break
            }
        }
        // a graha with other strains and a middling score is named moderate, as the Tajika scale has it
        if !words.isEmpty, !strains(code).contains(.low), strength(acting) < 10 { words.append("of moderate strength (\(score(acting)) of 20 in Pancha-vargiya Bala)") }
        var whole = words.isEmpty ? "" : through + Varsha.list(words)
        if strains(code).contains(.gandanta) {
            whole += (whole.isEmpty ? "" : ", and it stands ") + "at a gandanta degree (\(Names.dms(g.deg)) \(Names.rashi(g.sign))), the knot where a water sign meets a fire sign"
        }
        return whole
    }
    /// what carries the graha, as a phrase that follows "is"
    func liftWords(_ code: String) -> String {
        let acting = carrier(code)
        guard let a = graha(acting) else { return "" }
        let through = acting == code ? "" : "working through the lord of its sign, \(Varsha.name(acting)), which is "
        return through + Varsha.list(lifts(code).map {
            switch $0 {
            case .exalted: return "exalted in \(Names.rashi(a.sign))"
            case .own: return "in its own sign, \(Names.rashi(a.sign))"
            case .strong: return "strong at \(score(acting)) of 20"
            }
        })
    }

    /// what each kind of strain does to results, said once
    static func meaning(_ strain: Strain) -> String {
        switch strain {
        case .debilitated: return "A debilitated graha means well but has poor footing: what it promises tends to arrive late, in smaller measure, or only after a setback has been worked through."
        case .combust: return "A combust graha is overshadowed: its matters can go unnoticed or be overruled by pride, yours or someone else's, so results depend on patience and on not forcing recognition."
        case .gandanta: return "A gandanta degree is a point of instability where water meets fire: one element dissolving as another ignites. Expect some emotional strain, and the feeling of untying a knot, before intense change can become transformation."
        case .low: return "With little strength behind it, it cannot carry its promise unaided: results here depend on the extra effort you bring."
        }
    }

    /// how to work with each graha when it is well placed, and when it is not
    static let stride: [String: String] = [
        "Su": "Take the lead and let yourself be seen; decisions made in these weeks carry weight.",
        "Mo": "Trust your instincts and lean on the people who care for you; goodwill is easy to find now.",
        "Ma": "Act decisively and finish whatever needs force; your energy is clean and effective.",
        "Me": "Negotiate, write, study and sign; your judgement with detail is reliable.",
        "Ju": "Say yes to teaching, learning and growth; the advice you receive now is sound.",
        "Ve": "Enjoy, reconcile and invest in your relationships; comfort comes without a hidden cost.",
        "Sa": "Commit to the long task; structure you build in these weeks holds.",
        "Ra": "Try the unfamiliar route with your eyes open; the openings that appear now are real.",
        "Ke": "Simplify, and trust what you see clearly; letting go now frees energy.",
    ]
    static let mend: [String: String] = [
        "Su": "Keep pride out of it, look after your vitality, and don't measure yourself by recognition in these weeks.",
        "Mo": "Protect your sleep and routine, name what you feel before you act on it, and put off big decisions on a low day.",
        "Ma": "Pause before you react, put the energy into exercise or a physical task, and take care with tools, speed and sharp words.",
        "Me": "Double-check figures, dates and messages, put agreements in writing, and give your mind regular breaks.",
        "Ju": "Promise less than you think you can deliver, test the advice you are given, and keep faith through small daily practice.",
        "Ve": "Keep spending and indulgence modest, be honest rather than merely pleasant, and don't judge a relationship by one hard week.",
        "Sa": "Accept the slower pace, do the duty in front of you and rest properly; this is no time for shortcuts.",
        "Ra": "Check anything that looks too good, avoid sudden leaps, and keep to what you can verify.",
        "Ke": "Stay connected to people and routine, don't walk away from things abruptly, and give confusion time to clear.",
    ]

    // MARK: the Mudda dasha, period by period

    /// One period read by its lord's house and, above that, by its lord's condition. `told` and `houses` carry
    /// what earlier periods already explained, so no two periods give the same advice in the same words.
    func period(_ code: String, told: inout Set<Strain>, houses: inout [Int: String]) -> [String] {
        let house = max(1, self.house(of: code)), who = Varsha.name(code), Who = Varsha.capital(who)
        let helps = Varsha.helps(code, house: house), strains = self.strains(code), lifts = self.lifts(code)
        var lines = ["\(Who) sits in the \(Varsha.ordinal(house)) house of the year, so these weeks turn on \(Varsha.topics[house - 1]), in the manner of \(who): \(Varsha.brings[code] ?? "")."]

        if strains.isEmpty {
            if helps && !lifts.isEmpty {
                lines.append("This is a helpful house, and \(who) is \(liftWords(code)), so it can deliver what the house promises: things here move with little resistance. What it offers is \(Varsha.gift[code] ?? "").")
            } else if helps {
                lines.append("This is a helpful house, and \(who) is steady in the year's chart without being outstanding: effort here is rewarded in proportion to what you put in. What it offers is \(Varsha.gift[code] ?? "").")
            } else if !lifts.isEmpty {
                lines.append("This house asks for care, but \(who) is \(liftWords(code)), so it has the means to handle what comes up: difficulties in this area are workable and can be turned to advantage. The thing to watch is \(Varsha.shadow[code] ?? "").")
            } else {
                lines.append("This house asks for care rather than push. With \(who) the thing to watch is \(Varsha.shadow[code] ?? "").")
            }
        } else {
            lines.append(helps
                ? "The house is a favourable one, but \(who) is \(strainWords(code)). The gains of this house are real but not free: they come after friction, emotional strain or extra effort, and later than you would like."
                : "This is one of the more delicate stretches of the year: the house asks for care, and \(who) is \(strainWords(code)), so it has little to give and its difficulties are felt more keenly.")
            if let fresh = strains.first(where: { !told.contains($0) }) {
                lines.append(Varsha.meaning(fresh))
                told.insert(fresh)
            }
            if helps { lines.append("The thing to watch is \(Varsha.shadow[code] ?? "").") }
        }

        let easy = strains.isEmpty && (helps || !lifts.isEmpty)
        let key = house * 2 + (helps ? 1 : 0), mine = Varsha.capital(who).replacingOccurrences(of: "The ", with: "the ")
        if let earlier = houses[key] {
            lines.append(earlier == mine ? "This is the rest of \(who)'s period that opened the year: the same reading holds, so finish what you began then."
                : "This period returns to the house of \(earlier)'s period, so carry on with what you began then rather than starting afresh.")
        } else if strains.isEmpty && helps {
            lines.append("Make the most of it: \(Varsha.goodUse[house - 1]).")
        } else if helps {
            lines.append("It is still worth doing, at a slower pace and with lower expectations: \(Varsha.goodUse[house - 1]).")
        } else {
            lines.append("\(Varsha.capital(Varsha.care[house - 1])).")
        }
        houses[key] = houses[key] ?? mine
        lines.append((easy ? Varsha.stride[code] : Varsha.mend[code]) ?? "")
        if !strains.isEmpty && !helps { lines.append("Keep commitments light between these dates, and leave important beginnings for a stronger period.") }
        return lines
    }

    // MARK: the year lord and the Muntha

    func yearLordWords(_ code: String) -> [String] {
        let who = Varsha.name(code), house = max(1, self.house(of: code)), strains = self.strains(code), lifts = self.lifts(code)
        let helps = ![6, 8, 12].contains(house)
        var lines: [String] = []
        if strains.isEmpty {
            lines.append(lifts.isEmpty
                ? "Its strength is moderate and it is free of affliction: results come, through steady effort and with some friction along the way."
                : "\(Varsha.capital(who)) is \(liftWords(code)) in this year's chart, so these themes have real backing and tend to deliver.")
        } else {
            lines.append("In this year's chart \(who) is \(strainWords(code)). That does not cancel the themes above, but it changes how they arrive. " + Varsha.meaning(strains[0]))
        }
        let place = "\(Varsha.capital(who)) sits in the \(Varsha.ordinal(house)) house of the year, so much of this plays out through \(Varsha.topics[house - 1])."
        if !strains.isEmpty && helps {
            lines.append(place + " That is a favourable house, yet with the year lord under strain its gains come after friction and extra effort rather than as a gift.")
        } else if !strains.isEmpty {
            lines.append(place + " That house asks for care in its own right, so this is the area to handle most patiently this year: \(Varsha.care[house - 1]).")
        } else if helps {
            lines.append(place + " It is well placed there.")
        } else {
            lines.append(place + " The \(Varsha.ordinal(house)) is a difficult house for a year lord" + (lifts.isEmpty ? "" : ", though its strength helps it cope") + ": \(Varsha.care[house - 1]).")
        }
        return lines
    }

    /// what the Muntha's own house promises, held to what its lord can deliver
    var munthaTemper: String {
        let lord = munthesh, who = Varsha.name(lord)
        if !strains(lord).isEmpty {
            return "Read this with the Muntha's lord in mind. \(Varsha.capital(who)) is \(strainWords(lord)), so what this house promises comes slowly, in part, and only after effort; where the house is a testing one, its strain is felt more."
        }
        return lifts(lord).isEmpty ? "The Muntha's lord, \(who), is steady this year, so this holds in a moderate measure."
            : "The Muntha's lord, \(who), is \(liftWords(lord)), so this can be relied on."
    }
    func muntheshWords() -> [String] {
        let code = munthesh, who = Varsha.name(code), house = max(1, self.house(of: code))
        let easy = [1, 2, 3, 5, 9, 10, 11].contains(house), strains = self.strains(code), lifts = self.lifts(code)
        let lead = "\(Varsha.capital(who)), the lord of the Muntha, sits in the \(Varsha.ordinal(house)) house of the year, so the year's energy flows toward \(Varsha.topics[house - 1])."
        var lines: [String]
        if strains.isEmpty {
            lines = [lead + (easy ? " That is a supportive place for it: \(Varsha.goodUse[house - 1])." : " That place asks for care: \(Varsha.care[house - 1]).")]
            lines.append(lifts.isEmpty ? "Its strength this year is \(score(code)) of 20, which is moderate: the Muntha delivers in proportion to the effort put in."
                : "It is \(liftWords(code)), so the Muntha has a capable lord and can deliver what its house promises.")
        } else {
            lines = [lead + (easy ? " The house is a supportive one, but its lord is not in a state to give freely." : " That place asks for care: \(Varsha.care[house - 1]).")]
            lines.append("\(Varsha.capital(who)) is \(strainWords(code)). The Muntha delivers only as far as its lord is able, so expect the matters of this house to need more work, and more patience, than the house alone would suggest. \(Varsha.mend[code] ?? "")")
        }
        return lines
    }

    // MARK: Tajika yogas: Ithasala and Easarapha

    /// the orb of light each graha throws, in degrees
    static let orbs: [String: Double] = ["Su": 15, "Mo": 12, "Ma": 8, "Me": 7, "Ju": 9, "Ve": 7, "Sa": 9]
    /// the seven from the fastest to the slowest
    static let pace = ["Mo", "Me", "Ve", "Su", "Ma", "Ju", "Sa"]

    struct Link {
        var fast: String, slow: String
        var aspect: String, friendly: Bool?
        var gap: Double, orb: Double
        /// "Ithasala" while the two are closing within orb, "Easarapha" once they have begun to part, nil with no aspect or beyond orb
        var yoga: String?
    }

    /// The Tajika tie between two grahas: whether their signs aspect each other, how far their degrees are
    /// apart, and whether the swifter is still closing on the slower (Ithasala, the promise completes) or has
    /// already passed it (Easarapha, the moment has gone).
    func link(_ x: String, _ y: String) -> Link? {
        let pair = [x, y].sorted { (Varsha.pace.firstIndex(of: $0) ?? 9) < (Varsha.pace.firstIndex(of: $1) ?? 9) }
        guard x != y, let fast = graha(pair[0]), let slow = graha(pair[1]) else { return nil }
        let count = (slow.sign - fast.sign + 12) % 12 + 1
        let (aspect, friendly): (String, Bool?) = count == 1 ? ("Side by side", nil) : [5, 9].contains(count) ? ("Helping each other", true)
            : [3, 11].contains(count) ? ("Helping each other", true) : [4, 10].contains(count) ? ("In tension", false)
            : count == 7 ? ("Opposed", false) : ("None", nil)
        let gap = slow.deg - fast.deg, orb = ((Varsha.orbs[pair[0]] ?? 8) + (Varsha.orbs[pair[1]] ?? 8)) / 2
        var yoga: String? = nil
        if aspect != "None", abs(gap) <= orb {
            let closing = gap * (slow.speed - fast.speed) < 0
            yoga = closing ? (abs(gap) <= 1 ? "Poorna Ithasala" : "Ithasala") : "Easarapha"
        }
        return Link(fast: pair[0], slow: pair[1], aspect: aspect, friendly: friendly, gap: abs(gap), orb: orb, yoga: yoga)
    }

    /// the lord of the year's lagna, the lord of the year and the lord of the Muntha, each named once with its offices
    var chiefs: [(code: String, roles: String)] {
        var found: [(code: String, roles: [String])] = []
        for (code, role) in [(Chart.signLords[year.asc.sign], "lagna"), (yearLord.code, "year"), (munthesh, "Muntha")] {
            if let at = found.firstIndex(where: { $0.code == code }) { found[at].roles.append(role) } else { found.append((code, [role])) }
        }
        return found.map { ($0.code, Varsha.list($0.roles) + " lord") }
    }
    var links: [Link] {
        let codes = chiefs.map(\.code)
        return codes.indices.flatMap { i in codes.indices.filter { $0 > i }.compactMap { self.link(codes[i], codes[$0]) } }
    }
    func verdict(_ link: Link) -> String {
        let a = Varsha.capital(Varsha.name(link.fast)), b = Varsha.name(link.slow), gap = String(format: "%.1f", link.gap)
        let weak = [link.fast, link.slow].filter { !strains($0).isEmpty }.map(Varsha.name)
        let drag = weak.isEmpty ? "" : " Because \(Varsha.list(weak)) \(weak.count == 1 ? "is" : "are") under strain this year, expect it later and in smaller measure."
        switch link.yoga {
        case "Poorna Ithasala", "Ithasala":
            let near = link.yoga == "Poorna Ithasala" ? "are less than a degree apart and still closing, the strongest form of this link (Poorna Ithasala)" : "are \(gap)° apart and moving toward each other (Ithasala)"
            let how = link.friendly == true ? "Yes: what these two stand for this year comes together, and with help from others."
                : link.friendly == false ? "Yes, but the hard way: it comes together through obstacles, disagreement or a struggle, so expect to work for it."
                : "Yes: standing in the same sign they act as one, and what they stand for comes together."
            return "\(a) and \(b) \(near). \(how)\(drag)"
        case "Easarapha":
            return "\(a) and \(b) are \(gap)° apart and moving away from each other (Easarapha). No: the chance between these two has already passed. What they promise together is behind you, or fades after a hopeful start, so do not build plans on it this year."
        default:
            return link.aspect == "None"
                ? "\(a) and \(b) have no link this year: they stand in signs that do not face each other, so neither helps nor hinders the other. Each gives by its own strength alone."
                : "\(a) and \(b) face each other but are \(gap)° apart, too far for either to reach the other (their reach is \(String(format: "%.1f", link.orb))°). No link forms, so nothing is completed between them this year; each gives by its own strength alone."
        }
    }

    // MARK: slow transits from the birth Moon

    /// the passages over the birth Moon that make a year heavy, by the graha and its house from the Moon
    static func heavy(_ code: String, fromMoon house: Int) -> String? {
        switch (code, house) {
        case ("Sa", 8): return "Ashtama Shani, Saturn in the 8th from the Moon"
        case ("Sa", 12): return "the opening phase of Sade Sati, Saturn in the 12th from the Moon"
        case ("Sa", 1): return "the peak of Sade Sati, Saturn over the Moon itself"
        case ("Sa", 2): return "the closing phase of Sade Sati, Saturn in the 2nd from the Moon"
        case ("Ra", 1): return "Rahu crossing the sign of your birth Moon"
        case ("Ke", 1): return "Ketu crossing the sign of your birth Moon"
        default: return nil
        }
    }
    private static func heavyWords(_ code: String, _ house: Int) -> String {
        switch (code, house) {
        case ("Sa", 8): return "This is Ashtama Shani, one of the heaviest passages Saturn makes. Energy runs low, things take longer than they should, and matters you thought settled ask to be rebuilt. It is a time for endurance and simplicity, and it is hard on anyone; it says nothing against you."
        case ("Sa", 12): return "This opens Sade Sati, Saturn's seven and a half years around the Moon. The first phase works quietly: more expense, less rest, and a slow loosening of what no longer fits."
        case ("Sa", 1): return "This is the middle of Sade Sati, with Saturn on the Moon itself, the phase felt most personally. The mind carries weight, and responsibilities press. What you carry patiently now becomes lasting strength."
        case ("Sa", 2): return "This is the closing phase of Sade Sati. The pressure moves from the mind to money, family and speech; steadiness with all three brings the long passage to a good end."
        case ("Ra", 1): return "Rahu on the birth Moon stirs the mind: restlessness, wanting more than can be digested, and trouble telling a real opening from a mirage. Slow your decisions down."
        case ("Ke", 1): return "Ketu on the birth Moon cools the feelings: a sense of distance, of not quite belonging to your own life. It is a clearing-out, and it favours quiet, reflection and spiritual practice."
        default: return ""
        }
    }

    /// one of several ways of saying a thing, turned by the stay's place in the report, so neighbouring stays are
    /// never worded alike
    private static func vary(_ options: [String], _ turn: Int, _ salt: Int = 0) -> String { options[(turn + salt) % options.count] }

    /// One stay of a slow graha, read by its house from the birth Moon (Chandra) and by its dignity in the sign it
    /// is passing through. `first` is false when the same graha was already read in an earlier sign this year.
    /// The count from the lagna is read apart, in `lagnaTransit`.
    static func transit(_ code: String, fromMoon house: Int, fromLagna: Int? = nil, sign: Int, first: Bool, again: Bool = false, turn: Int = 0) -> [String] {
        let who = name(code), Who = capital(name(code)), n = ordinal(house), topic = topics[house - 1], rashi = Names.rashi(sign)
        let v = { (options: [String], salt: Int) in vary(options, turn, salt) }
        if again {
            return [v(["\(Who) comes back into \(rashi), the \(n) from your Moon, after stepping out of it earlier in the year. What was said of that stay applies again; this second pass is a chance to finish what the first began.",
                       "\(Who) returns to \(rashi) for a second pass over the \(n) from your Moon. The earlier reading holds, and loose ends from the first visit can be tied up now."], 0)]
        }
        let helps = transitHelps(code, fromMoon: house)
        let fallen = debilitated(code, sign: sign), high = Lore.exalted[code] == sign || (seven.contains(code) && Chart.signLords[sign] == code)
        let host = fallen || high ? 0 : Lore.natural[code]?[Chart.signLords[sign]] ?? 0
        let state = Lore.exalted[code] == sign ? "exalted in \(rashi)" : "in its own sign, \(rashi)"
        var lines = [v(["\(Who) moves through the \(n) house from your Moon, turning attention to \(topic).",
                        "With \(who) in the \(n) from your Moon, the focus falls on \(topic).",
                        "\(Who) now passes the \(n) from the birth Moon, the house of \(topic).",
                        "For this stretch \(who) occupies the \(n) from your Moon, where the themes are \(topic)."], 0)]
        if heavy(code, fromMoon: house) != nil { lines.append(heavyWords(code, house)) }
        let mixed = code == "Ju" && house == 1
        if mixed {
            // Jupiter over the Moon: the texts caution, practice finds warmth; its footing in the sign decides which leads
            lines.append("Jupiter joining your birth Moon brings warmth, confidence and visibility, and people look to you. The classical texts add a caution: it can unsettle your position and raise expenses through taking on too much.")
            lines.append(fallen ? "It is debilitated in \(rashi) for this stay, so the caution weighs more than the gift."
                : high ? "It is \(state) for this stay, so the generous side leads."
                : host > 0 ? "It is in a friend's sign, \(rashi), so the generous side leads."
                : host < 0 ? "It is in an enemy's sign, \(rashi), so the caution deserves real attention."
                : "Its sign neither helps nor hinders it, so expect both sides in equal measure.")
            lines.append("A good time to step forward, while keeping commitments and spending within what you can sustain.")
        } else if helps {
            let gift = Varsha.gift[code] ?? "", use = goodUse[house - 1]
            lines.append(v(["Counted from Chandra this is one of \(who)'s favourable places, and it can bring \(gift).",
                            "This is a helpful position for \(who), one that tends to offer \(gift).",
                            "\(Who) gives well from here: \(gift).",
                            "From the Moon this is a supportive place for \(who), and \(gift) are within reach."], 1))
            let footing: String? = fallen ? v(["Being debilitated in \(rashi), it gives in part, and gains come after some extra effort.", "Debilitated in \(rashi), its help is real but slower to arrive."], 2)
                : high ? v(["Being \(state), it is well placed to deliver in full.", "It is \(state), so the help comes in good measure."], 2)
                : host > 0 ? v(["In a friend's sign, \(rashi), it gives readily.", "\(rashi) is a friendly sign for it, so the help comes easily."], 2)
                : host < 0 ? v(["In an enemy's sign, \(rashi), the help comes with a little friction.", "\(rashi) is not an easy sign for it, so expect small obstacles along the way."], 2)
                : nil
            if let footing { lines.append(footing) }
            lines.append(fallen ? "It is still a good time to \(use), at a patient pace."
                : v(["A good time to \(use).", "It is worth using this window to \(use).", "This suits efforts to \(use).", "Use these months to \(use)."], 3))
        } else {
            let shadow = Varsha.shadow[code] ?? ""
            lines.append(v(["This is one of the more demanding places for \(who); it works more through pressure than ease.",
                            "Counted from Chandra this is a testing position for \(who), and progress may feel slower than usual.",
                            "\(Who) asks more than it gives straight away from here.",
                            "From the Moon this is a harder place for \(who), so patience goes further than force."], 1))
            let footing: String? = fallen ? v(["Debilitated in \(rashi), it is felt more keenly.", "Its debilitation in \(rashi) adds some weight to the stay."], 2)
                : high ? v(["Being \(state), though, it tests fairly: what it asks for, it tends to repay.", "It is \(state), so what it asks for, it tends to repay."], 2)
                : host > 0 ? v(["Its friendly sign, \(rashi), softens the edges.", "In a friend's sign, \(rashi), the strain is milder."], 2)
                : host < 0 ? v(["In an enemy's sign, \(rashi), it sits less comfortably.", "\(rashi) is an uneasy sign for it, which adds some friction."], 2)
                : nil
            if let footing { lines.append(footing) }
            lines.append(v(["Watch for \(shadow).", "Something to notice is \(shadow).", "What needs watching is \(shadow).", "Be mindful of \(shadow)."], 3) + " " + capital(care[house - 1]) + ".")
            if first { lines.append(mend[code] ?? "") }
        }
        return lines
    }

    /// what a slow graha's good and hard places from the lagna tend to show in outer life
    private static let lagnaGood: [String: String] = ["Ju": "growth, good counsel and help from others", "Sa": "steady progress that is earned and lasts",
                                                       "Ra": "drive, ambition and gains by unusual routes", "Ke": "a useful detachment and a sharper focus"]
    private static let lagnaHard: [String: String] = ["Ju": "promises that run ahead of what can be delivered", "Sa": "delays and a heavier load of responsibility",
                                                       "Ra": "confusion, restlessness and overreach", "Ke": "loss of interest, separations or sudden withdrawal"]
    private static let saturnFromLagna: [Int: String] = [
        1: "This is Saturn over the lagna. It falls on the body and the sense of self: energy may dip and responsibilities grow, and a simpler, steadier pace helps.",
        4: "This is Kantaka Shani from the lagna, Saturn in the 4th. Home, property and family matters ask for patience, and inner peace needs protecting.",
        7: "This is Kantaka Shani from the lagna, Saturn in the 7th. Partnerships and agreements are tested and move slowly; care and fairness carry them through.",
        10: "This is Kantaka Shani from the lagna, Saturn in the 10th. Work is heavy and standing is tested, but the 10th is also a house where Saturn grows, so the effort builds over time.",
    ]

    /// One stay of a slow graha counted from the lagna: what it does in outer life, apart from how it is felt.
    /// `fromMoon` is its house from the Moon, used only to say whether the two counts agree.
    static func lagnaTransit(_ code: String, house: Int, fromMoon: Int, sign: Int, again: Bool = false, turn: Int = 0) -> [String] {
        let who = name(code), Who = capital(name(code)), n = ordinal(house), topic = topics[house - 1].replacingOccurrences(of: "you yourself: ", with: ""), rashi = Names.rashi(sign)
        let v = { (options: [String], salt: Int) in vary(options, turn, salt + 1) }
        if again { return [v(["\(Who) returns to \(rashi), the \(n) house from the lagna, and the reading above applies again.", "A second pass by \(who) through the \(n) house from the lagna: the earlier reading holds."], 0)] }
        var lines = [v(["Counted from the lagna, \(who) passes the \(n) house: \(topic).",
                        "From the lagna, \(who) stands in the \(n) house, where outer events touch \(topic).",
                        "In outer life \(who) works through the \(n) house from the lagna, the house of \(topic).",
                        "\(Who) crosses the \(n) house from the lagna; the matters in play are \(topic)."], 0)]
        let tone = lagnaTone(code, house: house)
        if code == "Sa", let named = saturnFromLagna[house] { lines.append(named) }
        else if tone > 0 {
            lines.append(v(["This is a constructive place for \(who), and it tends to bring \(lagnaGood[code] ?? "help") in these matters.",
                            "\(Who) does well here: events in these areas can move forward, with \(lagnaGood[code] ?? "support").",
                            "A favourable house for \(who) to pass, pointing to \(lagnaGood[code] ?? "help") where these matters are concerned."], 1))
        } else if tone < 0 {
            lines.append(v(["This is a harder house for \(who) to pass, so these matters may need extra care; what tends to show is \(lagnaHard[code] ?? "strain").",
                            "\(Who) is less at ease here. Events in these areas may move slowly, and the thing to allow for is \(lagnaHard[code] ?? "strain").",
                            "A more demanding house for \(who); give these matters time and attention, and allow for \(lagnaHard[code] ?? "strain")."], 1))
        } else {
            lines.append(v(["The house is neither easy nor hard for \(who), so what it brings rests mostly on the running dasha.",
                            "A neutral house for \(who): it colours these matters without pushing them either way."], 1))
        }
        let moonTone = code == "Ju" && fromMoon == 1 ? 0 : transitHelps(code, fromMoon: fromMoon) ? 1 : -1
        let lagnaSide = code == "Sa" && [1, 4, 7].contains(house) ? -1 : tone
        if moonTone != 0 && lagnaSide != 0 {
            lines.append(moonTone == lagnaSide
                ? (moonTone > 0 ? v(["The Chandra reading points the same way, so the support is both felt and seen.", "This agrees with the count from the Moon: what feels good inwardly also shows outwardly."], 2)
                                : v(["The Chandra reading points the same way, so modest, steady plans serve best.", "The count from the Moon agrees, so this is a stay to move through gently and without hurry."], 2))
                : (moonTone > 0 ? v(["The Chandra reading is kinder, so it may feel better inwardly than events suggest.", "From the Moon this stay is supportive, so inner steadiness can carry outer delays."], 2)
                                : v(["The Chandra reading is harder, so outer matters may go well even while it feels demanding.", "From the Moon this stay is testing, yet events here can move forward; the strain is felt more than it shows."], 2)))
        }
        return lines
    }

    /// how a slow graha's house from the lagna reads: Jupiter does well in the angles, the trines, the 2nd and
    /// the 11th; Saturn and the nodes in the 3rd, 6th, 10th and 11th. 1 good, 0 neutral, -1 hard.
    static func lagnaTone(_ code: String, house: Int) -> Int {
        if code == "Ju" { return [6, 8, 12].contains(house) ? -1 : house == 3 ? 0 : 1 }
        return [3, 6, 10, 11].contains(house) ? 1 : [1, 4, 8, 12].contains(house) ? -1 : 0
    }
    /// The same stay counted from the lagna, set against the count from the Moon. The Moon shows how a transit
    /// is felt; the lagna shows what it does in the outer life. Where they disagree the reading is mixed.
    static func lagnaWords(_ code: String, house: Int, fromMoon: Int) -> String {
        let tone = lagnaTone(code, house: house)
        let place = "the \(ordinal(house)) house (\(topics[house - 1].replacingOccurrences(of: "you yourself: ", with: "")))"
        switch (fromMoon, tone) {
        case (1, 1): return "Counted from your lagna it is in \(place), also a good place for it, so the two counts agree and the support holds."
        case (-1, -1): return "Counted from your lagna it is in \(place), also a hard place for it, so the two counts agree: keep expectations modest in these matters."
        case (1, -1): return "Counted from your lagna, though, it is in \(place), a hard place for it. The two counts disagree, so the support is felt inwardly more than it shows in events."
        case (-1, 1): return "Counted from your lagna, though, it is in \(place), a good place for it. The two counts disagree, so read this stay as mixed: events in those matters can go well even while the mind feels the strain."
        case (0, 1): return "Counted from your lagna it is in \(place), a good place for it, which adds to the favourable side."
        case (0, -1): return "Counted from your lagna it is in \(place), a hard place for it, which adds to the cautious side."
        default: return "Counted from your lagna it is in \(place), a neutral place for it, so the count from the Moon stands as given."
        }
    }

    // MARK: the year as a whole

    /// The year lord, the Muntha's lord and the heavy passages over the birth Moon, weighed together before
    /// anything else is said. `passages` are the heavy transits with the dates they hold, already in words.
    func synthesis(passages: [String]) -> [String] {
        let lord = yearLord.code, muntha = munthesh
        let strained = Array(Set([lord, muntha])).filter { !strains($0).isEmpty }.sorted()
        let role = { (code: String) in code == lord && code == muntha ? "lord of the year and of the Muntha" : code == lord ? "lord of the year" : "lord of the Muntha" }
        let state = { (code: String) in "\(Varsha.capital(Varsha.name(code))), \(role(code)), is \(self.strains(code).isEmpty ? (self.lifts(code).isEmpty ? "steady, neither strong nor afflicted" : self.liftWords(code)) : self.strainWords(code))" }
        let both = (lord == muntha ? [lord] : [lord, muntha]).map(state).joined(separator: ". ") + "."
        var lines: [String] = []

        if !passages.isEmpty {
            lines.append("It is kinder to say this plainly at the start: this is not a year of smooth sailing. Over the year you pass through \(Varsha.list(passages)).")
            lines.append("These are among the heavier passages a person goes through, and nearly everyone feels them: lower energy, slower results, and old arrangements quietly coming apart so that sounder ones can be built. This is a year of heavy lifting, patience and internal recalibration. Its pace is set by endurance, not ambition, and feeling tired or unsure during it is not a failing on your part.")
            lines.append(strained.isEmpty
                ? "The annual chart gives real support inside that. \(both) So there are gains to be had this year, though they are earned, and the pages that follow show where."
                : "The annual chart points the same way. \(both) Read the favourable statements on the following pages in that light: they describe what becomes available after effort, not what arrives by itself.")
        } else if strained.isEmpty {
            lines.append("No heavy passage of Saturn, Rahu or Ketu falls on your birth Moon this year, and the annual chart is in fair order. \(both) This is a comparatively open year: effort goes where you send it.")
        } else {
            lines.append("No heavy passage of Saturn, Rahu or Ketu falls on your birth Moon this year, which keeps the background steady. The annual chart itself asks for patience, though. \(both)")
            lines.append("So this is a year of mixed results: progress is possible, but it comes after friction, strain or extra effort in the areas these grahas govern. Read the favourable statements on the following pages in that light.")
        }

        let steady = Varsha.seven.filter { strains($0).isEmpty && strength($0) >= 10 }.sorted { strength($0) > strength($1) }
        let open = steady.first { ![6, 8, 12].contains(self.house(of: $0)) }
        if let best = open ?? steady.first {
            let house = max(1, self.house(of: best))
            lines.append("The most dependable support this year comes from \(Varsha.name(best)), " + (open == steady.first ? "the strongest unafflicted graha of the annual chart" : "a strong and unafflicted graha of the annual chart") + " (\(score(best)) of 20), in the \(Varsha.ordinal(house)) house: \(Varsha.topics[house - 1]). " + (open == nil ? "That is a demanding house, so its help comes through effort, service or letting go rather than through ease." : "When other things are slow, lean there."))
        }
        let weak = Varsha.seven.filter { !strains($0).isEmpty }
        if !weak.isEmpty {
            lines.append("Under strain in the annual chart: " + weak.map { "\(Varsha.name($0)), \(strainWords($0))" }.joined(separator: "; ") + ". Wherever these appear below, their good results are conditional.")
        }
        return lines
    }
}
