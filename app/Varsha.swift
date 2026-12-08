import SwiftUI

/// Varshaphala, the annual chart of the Tajika tradition, in full: the chart of the Sun's return, the Muntha,
/// the two strengths (Harsha Bala and Pancha-vargiya Bala), the five office-bearers and the lord of the year,
/// and the Mudda dasha that divides the year.
///
/// Every rule here was checked figure by figure against a Parashara's Light Varshaphala for a 1971 birth and
/// its 2026 return: positions, the Bhrigu point, both strength tables, the five office-bearers, the year lord,
/// the Muntha and all ten Mudda dasha dates agree.
struct Varsha {
    let natal: Chart
    /// the sky at the moment the Sun returns to its birth longitude
    let year: Chart
    /// completed years of life at that return
    let age: Int

    static let seven = ["Su", "Mo", "Ma", "Me", "Ju", "Ve", "Sa"]
    /// days from one return to the next: the sidereal year
    static let length = 365.256363

    /// Find the return for a year of life: step from the sidereal year's estimate by the Sun's own speed.
    static func find(engine: Engine, birth: Birth, natal: Chart, age: Int, node: String, ayanamsa: String) throws -> Varsha {
        guard let sun = natal.graha("Su") else { throw CocoaError(.featureUnsupported) }
        let zone = birth.timeZone ?? TimeZone(secondsFromGMT: 0)!
        var day = natal.jd + Double(age) * length
        var found: Chart? = nil
        for _ in 0..<6 {
            let hours = Double(zone.secondsFromGMT(for: Names.date(julianDay: day))) / 3600
            let sky = try engine.chart(julianDay: day, latitude: birth.latitude, longitude: birth.longitude, node: node, ayanamsa: ayanamsa, zoneHours: hours)
            found = sky
            guard let now = sky.graha("Su") else { break }
            let off = (now.lon - sun.lon + 540).truncatingRemainder(dividingBy: 360) - 180
            if abs(off) < 0.000003 { break }
            day -= off / max(0.9, now.speed)
        }
        guard let year = found else { throw CocoaError(.featureUnsupported) }
        return Varsha(natal: natal, year: year, age: age)
    }

    /// the year of life running on a day: the completed years at the latest return
    static func age(on day: Double, natal: Chart) -> Int { max(0, Int((day - natal.jd) / length)) }

    // MARK: places in the year's chart

    func graha(_ code: String) -> Graha? { year.graha(code) }
    func house(ofSign sign: Int) -> Int { (sign - year.asc.sign + 12) % 12 + 1 }
    func house(of code: String) -> Int { graha(code).map { house(ofSign: $0.sign) } ?? 0 }
    /// the year begins by night when the Sun stands below the horizon: ahead of the rising degree by less than half the circle
    var night: Bool {
        guard let sun = graha("Su") else { return false }
        return (sun.lon - year.asc.lon + 360).truncatingRemainder(dividingBy: 360) < 180
    }

    // MARK: Muntha

    /// the birth lagna carried forward one sign for each completed year
    var munthaSign: Int { (natal.asc.sign + age) % 12 }
    var munthaHouse: Int { house(ofSign: munthaSign) }
    var munthesh: String { Chart.signLords[munthaSign] }

    // MARK: Harsha Bala

    private static let harshaHouse = ["Su": 9, "Mo": 3, "Ma": 6, "Me": 1, "Ju": 11, "Ve": 5, "Sa": 12]
    private static let female: Set<String> = ["Mo", "Me", "Ve", "Sa"]

    /// Four sources of five points each: its own house of joy; its own or exaltation sign; a female graha in
    /// houses 1 to 3 and 7 to 9, a male one in the others; a female graha when the year begins by night, a male
    /// one by day.
    func harsha(_ code: String) -> [Int] {
        guard let g = graha(code) else { return [0, 0, 0, 0] }
        let h = house(ofSign: g.sign), isFemale = Varsha.female.contains(code)
        let place = Varsha.harshaHouse[code] == h
        let dignity = Chart.signLords[g.sign] == code || Lore.exalted[code] == g.sign
        let gender = (isFemale ? [1, 2, 3, 7, 8, 9] : [4, 5, 6, 10, 11, 12]).contains(h)
        return [place ? 5 : 0, dignity ? 5 : 0, gender ? 5 : 0, isFemale == night ? 5 : 0]
    }

    // MARK: Pancha-vargiya Bala

    /// How one graha regards another in the Tajika way, by where the other stands from it in the year's chart:
    /// a friend in the 3rd, 5th, 9th or 11th, neutral in the 2nd, 6th, 8th or 12th, an enemy in the 1st, 4th,
    /// 7th or 10th. nil when the two are the same graha.
    func regard(of code: String, toward lord: String) -> Int? {
        if code == lord { return nil }
        guard let a = graha(code), let b = graha(lord) else { return 0 }
        let count = (b.sign - a.sign + 12) % 12 + 1
        return [3, 5, 9, 11].contains(count) ? 1 : [2, 6, 8, 12].contains(count) ? 0 : -1
    }
    /// the whole of a strength in a division the graha rules itself, three quarters in a friend's, half in a neutral's, a quarter in an enemy's
    private func share(_ code: String, _ lord: String, of whole: Double) -> Double {
        switch regard(of: code, toward: lord) {
        case nil: return whole
        case 1: return whole * 0.75
        case 0: return whole * 0.5
        default: return whole * 0.25
        }
    }

    /// the degree of deepest fall of each graha, as a longitude
    private static let fall: [String: Double] = ["Su": 190, "Mo": 213, "Ma": 118, "Me": 345, "Ju": 275, "Ve": 177, "Sa": 20]
    /// the Tajika haddas: in each sign, five unequal portions and their lords, by the degree each ends at
    private static let haddas: [[(lord: String, end: Double)]] = [
        [("Ju", 6), ("Ve", 12), ("Me", 20), ("Ma", 25), ("Sa", 30)], [("Ve", 8), ("Me", 14), ("Ju", 22), ("Sa", 27), ("Ma", 30)],
        [("Me", 6), ("Ve", 12), ("Ju", 17), ("Ma", 24), ("Sa", 30)], [("Ma", 7), ("Ve", 13), ("Me", 19), ("Ju", 26), ("Sa", 30)],
        [("Ju", 6), ("Ve", 11), ("Sa", 18), ("Me", 24), ("Ma", 30)], [("Me", 7), ("Ve", 17), ("Ju", 21), ("Ma", 28), ("Sa", 30)],
        [("Sa", 6), ("Me", 14), ("Ju", 21), ("Ve", 28), ("Ma", 30)], [("Ma", 7), ("Ve", 11), ("Me", 19), ("Ju", 24), ("Sa", 30)],
        [("Ju", 12), ("Ve", 17), ("Me", 21), ("Ma", 26), ("Sa", 30)], [("Me", 7), ("Ju", 14), ("Ve", 22), ("Sa", 26), ("Ma", 30)],
        [("Ve", 7), ("Me", 13), ("Ju", 20), ("Ma", 25), ("Sa", 30)], [("Ve", 12), ("Ju", 16), ("Me", 19), ("Ma", 28), ("Sa", 30)],
    ]
    /// the Tajika drekkanas: thirty-six thirds of a sign, ruled in turn from Mars in the first of Mesha
    private static let faces = ["Ma", "Su", "Ve", "Me", "Mo", "Sa", "Ju"]

    func haddaLord(_ g: Graha) -> String { Varsha.haddas[g.sign].first { g.deg < $0.end }?.lord ?? "Sa" }
    func drekkanaLord(_ g: Graha) -> String { Varsha.faces[(g.sign * 3 + min(2, Int(g.deg / 10))) % 7] }

    /// The five strengths of a graha in the year's chart: by sign (of 30), by nearness to exaltation (of 20), by
    /// hadda (of 15), by drekkana (of 10) and by navamsa (of 5).
    func pancha(_ code: String) -> [Double] {
        guard let g = graha(code) else { return [0, 0, 0, 0, 0] }
        var apart = abs(g.lon - (Varsha.fall[code] ?? 0)).truncatingRemainder(dividingBy: 360)
        if apart > 180 { apart = 360 - apart }
        return [share(code, Chart.signLords[g.sign], of: 30), apart / 9, share(code, haddaLord(g), of: 15),
                share(code, drekkanaLord(g), of: 10), share(code, Chart.signLords[g.navamsa], of: 5)]
    }
    /// a quarter of the five together: of 20
    func strength(_ code: String) -> Double { pancha(code).reduce(0, +) / 4 }
    static func grade(_ strength: Double) -> String { strength >= 10 ? "strong" : strength >= 5 ? "of moderate strength" : "weak" }

    // MARK: the five office-bearers and the lord of the year

    private static let trirashiByDay = ["Su", "Ve", "Sa", "Ve", "Ju", "Mo", "Me", "Ma", "Sa", "Ma", "Ju", "Mo"]
    private static let trirashiByNight = ["Ju", "Mo", "Me", "Ma", "Su", "Ve", "Sa", "Ve", "Sa", "Ma", "Ju", "Mo"]

    var officers: [(office: String, code: String)] {
        let trirashi = (night ? Varsha.trirashiByNight : Varsha.trirashiByDay)[year.asc.sign]
        let light = Chart.signLords[(night ? graha("Mo") : graha("Su"))?.sign ?? 0]
        return [("Muntha Lord", munthesh), ("Janma Lagna Lord", Chart.signLords[natal.asc.sign]), ("Varsha Lagna Lord", Chart.signLords[year.asc.sign]),
                ("Trirashi Lord", trirashi), ("Dinaratri Lord", light)]
    }
    /// a graha looks at the year's lagna from every house but the 2nd, 6th, 8th and 12th
    func seesLagna(_ code: String) -> Bool { ![2, 6, 8, 12].contains(house(of: code)) }

    /// The lord of the year: the strongest of the five office-bearers that looks at the year's lagna. The Moon
    /// does not take the office while another qualifies; if none looks at the lagna, the strongest of the five does.
    var yearLord: (code: String, why: String) {
        let holders = Array(Set(officers.map(\.code)))
        let ranked = { (codes: [String]) in codes.sorted { self.strength($0) != self.strength($1) ? self.strength($0) > self.strength($1) : $0 < $1 } }
        let seeing = ranked(holders.filter(seesLagna)), others = seeing.filter { $0 != "Mo" }
        let name = { (code: String) in Names.lords[code] ?? code }
        if let first = others.first {
            let passed = seeing.first == "Mo" ? " The Moon is stronger but does not take the office while another qualifies." : ""
            return (first, "Of the five office-bearers, \(seeing.map(name).joined(separator: " and ")) look\(seeing.count == 1 ? "s" : "") at the year's lagna.\(passed) \(name(first)) is the strongest of those that qualify.")
        }
        if seeing.first == "Mo" {
            let host = Chart.signLords[graha("Mo")?.sign ?? 0]
            return (host, "Only the Moon among the office-bearers looks at the year's lagna, and the Moon does not take the office itself: it passes to \(name(host)), lord of the Moon's sign.")
        }
        let first = ranked(holders.filter { $0 != "Mo" }).first ?? munthesh
        return (first, "None of the office-bearers looks at the year's lagna, so the strongest of them, \(name(first)), takes the office.")
    }

    // MARK: Mudda dasha

    private static let muddaOrder = ["Su", "Mo", "Ma", "Ra", "Ju", "Sa", "Me", "Ke", "Ve"]
    private static let muddaDays: [Double] = [18, 30, 21, 54, 48, 57, 51, 21, 60]

    /// The year divided as the Vimshottari cycle is, in days for years. The first lord is counted from the birth
    /// nakshatra and the completed years; it begins part-way through, by how far the birth Moon had come through
    /// its nakshatra, and the rest of its share closes the year.
    var mudda: [(lord: String, start: Double, end: Double)] {
        guard let moon = natal.graha("Mo") else { return [] }
        let first = ((moon.nak + age - 1) % 9 + 8) % 9
        let span = 360.0 / 27, done = moon.lon.truncatingRemainder(dividingBy: span) / span, scale = Varsha.length / 360
        var periods: [(lord: String, start: Double, end: Double)] = [], at = year.jd
        for step in 0...9 {
            let index = (first + step) % 9
            let days = Varsha.muddaDays[index] * scale * (step == 0 ? 1 - done : step == 9 ? done : 1)
            if days > 0.01 { periods.append((Varsha.muddaOrder[index], at, at + days)) }
            at += days
        }
        return periods
    }
}

// MARK: - the reading, in plain modern words

extension Varsha {
    static let brings: [String: String] = [
        "Su": "confidence, visibility and questions of authority and self-direction",
        "Mo": "feeling, care, home life and the people closest to you",
        "Ma": "drive, courage and the urge to act quickly",
        "Me": "thinking, conversation, learning and business",
        "Ju": "growth, guidance, optimism and a sense of meaning",
        "Ve": "relationships, pleasure, beauty and comfort",
        "Sa": "responsibility, structure, patience and long-term work",
        "Ra": "ambition, appetite and a pull toward the new and unfamiliar",
        "Ke": "letting go, turning inward and sudden clarity",
    ]
    static let topics = [
        "you yourself: your body, your energy and how you show up",
        "money, possessions, family and the way you speak",
        "initiative, skills, siblings, short trips and getting your message across",
        "home, property, your mother and your peace of mind",
        "creativity, children, romance, study and good judgement",
        "health routines, daily work, debts and competition",
        "partnership, marriage, clients and your dealings with other people",
        "shared money, deep change, vulnerability and what is kept hidden",
        "good fortune, teachers, travel, belief and higher learning",
        "career, reputation and your responsibilities in the world",
        "income, gains, friends, networks and hopes coming true",
        "rest, retreat, expenses, faraway places and letting go",
    ]
    static let goodUse = [
        "start what you have been putting off, and look after your vitality",
        "put your finances in order and say what needs saying, kindly",
        "make the call, write the proposal, learn the skill",
        "improve your home life and take real rest",
        "create, study, and enjoy the people you love",
        "tighten your routines, clear debts and do the hard task first",
        "invest in your partnerships and negotiate openly",
        "do the deep work: research, therapy, or restructuring shared finances",
        "travel, study, and ask advice from someone you respect",
        "take on responsibility and let your work be seen",
        "ask for what you want, widen your circle and collect what you are owed",
        "step back, reflect, give generously and finish old business",
    ]
    static let care = [
        "watch your energy and health, and try not to force things or take them personally",
        "watch your spending and sharp words at home, and avoid financial risks",
        "hold back rash messages, avoid quarrels with siblings or neighbours, and travel carefully",
        "tension at home or over property may surface, so protect your rest and your peace of mind",
        "avoid speculation and hasty gambles in love or creative work, and be patient with children",
        "look after your health, stay out of disputes and take on no new debt",
        "relationships may feel strained, so listen more and sign nothing in a hurry",
        "expect the unexpected: keep things simple and take no risks with money or your body",
        "plans, travel or advice may disappoint, so check your facts and stay flexible",
        "pressure may come from work or from people in authority: do the job well and stay out of power struggles",
        "gains may be delayed or friends unreliable, so don't count on promises yet",
        "expenses, tiredness or isolation can build, so budget, sleep well and avoid escapism",
    ]
    static let benefics: Set<String> = ["Mo", "Me", "Ju", "Ve"]
    static func ordinal(_ n: Int) -> String { Chart.ordinal(n) }
    private static func name(_ code: String) -> String { (["Su", "Mo"].contains(code) ? "the " : "") + (Names.lords[code] ?? code) }
    private static func capital(_ words: String) -> String { words.prefix(1).uppercased() + words.dropFirst() }

    /// a graha in a house of the year: gentle grahas help except in the 6th, 8th and 12th; forceful ones help in the 3rd, 6th, 10th and 11th
    static func helps(_ code: String, house: Int) -> Bool { benefics.contains(code) ? ![6, 8, 12].contains(house) : [3, 6, 10, 11].contains(house) }

    /// what each graha adds when it is working well, and what to watch when it is under strain
    static let gift: [String: String] = [
        "Su": "clarity about what you want and the nerve to lead", "Mo": "warmth, intuition and people who are glad to help",
        "Ma": "energy to get things done and courage to decide", "Me": "a quick mind, good timing with words and useful contacts",
        "Ju": "good advice, generosity and a wider view", "Ve": "charm, ease and the pleasure of good company",
        "Sa": "staying power and results that last", "Ra": "bold ideas and openings from unexpected quarters", "Ke": "insight and freedom from what you no longer need",
    ]
    static let shadow: [String: String] = [
        "Su": "pride and clashes with people in charge", "Mo": "changing moods and taking things to heart",
        "Ma": "impatience, heat and acting before thinking", "Me": "overthinking, mixed messages and small errors",
        "Ju": "over-optimism and promising more than can be delivered", "Ve": "overindulgence and avoiding what is uncomfortable",
        "Sa": "delay, heaviness and a tendency to expect the worst", "Ra": "overreach, restlessness and offers that look too good",
        "Ke": "disconnection, distraction and abrupt changes of heart",
    ]

    static func period(_ code: String, house: Int) -> [String] {
        let lead = "\(capital(name(code))) sits in the \(ordinal(house)) house of the year, so these weeks bring \(brings[code] ?? "") to \(topics[house - 1])."
        return helps(code, house: house)
            ? [lead, "This is a helpful placement: things in this area tend to move, and effort is rewarded. What \(name(code)) offers here is \(gift[code] ?? "").", "Make the most of it: \(goodUse[house - 1])."]
            : [lead, "This placement asks for care rather than push. With \(name(code)) the thing to watch is \(shadow[code] ?? "").", "\(capital(care[house - 1])).", "It passes with the period; steady handling now prevents most of the trouble."]
    }

    static let yearThemes: [String: String] = [
        "Su": "This is a year about leadership, visibility and standing on your own feet. Matters to do with authority, your father or employer, your vitality and being recognised come to the front.",
        "Mo": "This is a year coloured by feeling, home, family and your dealings with the public. Emotional wellbeing, your mother, changes of place and mood, and what nourishes you are central.",
        "Ma": "This is a year of action: courage, competition, property, siblings and physical energy. Things move fast, so channel the drive and avoid needless conflict.",
        "Me": "This is a year of the mind: study, writing, trade, negotiation, technology and many small movements. It favours learning and business; guard against scattered attention.",
        "Ju": "This is a year of growth and meaning: teachers, children, wealth, wisdom and good counsel. Opportunity tends to come through generosity and through learning.",
        "Ve": "This is a year about relationships, comfort, art and enjoyment. Partnership, beauty, money spent on pleasure, and reconciliation are highlighted.",
        "Sa": "This is a year of responsibility and slow, real progress. Work, duty, structure, older people and endurance are the themes. What you build patiently lasts; shortcuts do not.",
    ]
    static func yearStrength(_ strength: Double) -> String {
        strength >= 10 ? "It is strong in this year's chart, so these themes come easily and tend to deliver."
            : strength >= 5 ? "Its strength is moderate: results come, but through steady effort and with some friction along the way."
            : "It is weak in this year's chart: keep expectations modest in these areas, plan carefully and lean on the support you have."
    }

    static let munthaHouses = [
        "The year turns on you. Health, confidence and fresh starts are favoured, and taking the initiative is rewarded.",
        "The focus is on earnings, savings, food and family. It is a good year to build your resources and to speak with care.",
        "Courage and effort pay off. The year favours skills, communication, siblings and short journeys.",
        "Attention goes to home, property, your mother and your peace of mind. Things can feel unsettled, so look after your domestic base and your rest.",
        "Creativity, children, study and good advice flourish. This is a year to enjoy and to learn.",
        "Health, workload, debts and rivals need managing. Keep your routines strong and stay out of needless disputes.",
        "Relationships and partnerships take centre stage, and they may test you. Be patient with a spouse or partner, careful with contracts and joint decisions, and protective of your energy. Handled well, this is the year a partnership gets honest.",
        "This is a year of change beneath the surface. Take care with health, shared money and risk. It is a good year for research, healing and letting go of what is finished.",
        "Good fortune, travel, teachers and belief support you. It is a fine year for study, pilgrimage and a wider view of life.",
        "Career and reputation rise. Responsibility grows, and your effort is seen.",
        "Gains, friends and hopes fulfilled. This is a good year for income and for your networks.",
        "Expenses, rest, distance and retreat. Budget carefully and use the year for inner work, time abroad, or closing chapters.",
    ]
    static let munthaLords: [String: String] = [
        "Su": "In the Sun's sign it adds confidence and contact with people in authority, with some pride and heat to keep in check.",
        "Mo": "In the Moon's sign it brings emotional ease, care, goodwill and comfort when things around it are supportive, and moodiness or restlessness when they are not. It is a good sign for health, calm, new beginnings and recognition.",
        "Ma": "In a sign of Mars it adds drive and courage; watch your temper, haste and small injuries.",
        "Me": "In a sign of Mercury it sharpens thinking, learning, trade and friendships.",
        "Ju": "In a sign of Jupiter it brings optimism, good counsel, respect and growth.",
        "Ve": "In a sign of Venus it brings pleasure, affection, comfort and enjoyment of the arts.",
        "Sa": "In a sign of Saturn it asks for patience and discipline; progress is slow but solid.",
    ]
    static func muntheshWords(_ code: String, house: Int) -> String {
        let easy = [1, 2, 3, 5, 9, 10, 11].contains(house)
        return "\(capital(name(code))), the lord of the Muntha, sits in the \(ordinal(house)) house of the year, so the year's energy flows toward \(topics[house - 1]). "
            + (easy ? "That is a supportive place for it: \(goodUse[house - 1])." : "That place asks for care: \(care[house - 1]).")
    }

    /// a slow graha passing through a house counted from the birth Moon
    static func transitHelps(_ code: String, fromMoon house: Int) -> Bool {
        switch code {
        case "Ju": return [2, 5, 7, 9, 11].contains(house)
        case "Sa": return [3, 6, 11].contains(house)
        default: return [3, 6, 10, 11].contains(house)
        }
    }
    static func transit(_ code: String, fromMoon house: Int) -> [String] {
        let lead = "\(capital(name(code))) moves through the \(ordinal(house)) house from your birth Moon, bringing \(brings[code] ?? "") to \(topics[house - 1])."
        return transitHelps(code, fromMoon: house)
            ? [lead, "This is one of the supportive positions for \(name(code)), which offers \(gift[code] ?? "").", "A good time to \(goodUse[house - 1])."]
            : [lead, "This is one of the testing positions for \(name(code)): it works more by pressure than by ease, and the thing to watch is \(shadow[code] ?? "").", "\(capital(care[house - 1])).", "Slow transits like this one teach through repetition; small, consistent choices matter more than big moves."]
    }
}
