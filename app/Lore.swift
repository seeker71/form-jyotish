import Foundation

/// The general understandings a reader brings to a chart: what each house, sign and nakshatra stands for.
/// Kept to what the tradition broadly agrees on; nothing here is a prediction.
enum Lore {
    /// gandanta, from Light on Life's passage with the user's water-meets-fire framing; the book's core line kept intact
    static let gandantaWords = "Gandanta: a point of instability where water meets fire. These are the last 3°20′ of the water signs (Cancer, Scorpio, Pisces) and the first 3°20′ of the fire signs that follow (Leo, Sagittarius, Aries), where Ashlesha, Jyeshtha and Revati give way to Magha, Mula and Ashvini. Ganda means 'cheek', the juncture of the celestial face, and Gandanta is a double sandhi: a junction of two rashis and of two nakshatras at once. One element is dissolving as another ignites, so a graha here stands on unsettled ground: very weak, and indicating major problems in the areas it rules unless strengthened by remedies. It often marks a knot to be untied in this life, where intense change can become transformation."
    /// the dark or waning Moon, as the user chose to word it: reflective first, then Light on Life's warning, with care
    /// the waxing or bright Moon, worded to match the dark Moon's text
    static func brightMoon() -> String {
        "A waxing (bright) Moon is outgoing and building: energy and confidence tend to grow over time, and what the chart shows tends to improve. The brighter the Moon at birth, the more stamina, resilience and tolerance it lends."
    }
    static func darkMoon() -> String {
        "A waning (dark) Moon is reflective: the mind turns inward. The book also warns of stagnation, diminution and dearth. Progress can stall, reserves of energy, confidence or resources can wear down, and something needed, such as support or emotional nourishment, may feel scarce. Tending these gently, with rest, routine and support, helps the reflective side come through."
    }
    /// what each house covers, 1 to 12
    static let houses = [
        "the self: body, vitality, character, how life is met",
        "resources: wealth, family, speech, food",
        "effort: courage, younger siblings, skills, short journeys",
        "home: mother, land, vehicles, inner peace",
        "creation: children, intelligence, learning, past merit",
        "service and repair: work, health routines, debts cleared, opponents met, and the loss they can cost",
        "the other: marriage, partnership, trade",
        "depth, renewal and surrender: longevity, change, the hidden, shared resources, loss",
        "fortune: dharma, father, teachers, long journeys",
        "action: career, standing, authority",
        "gains: income, elder siblings, friends, fulfilment",
        "release and loss: giving, expense, rest, retreat, distant places, surrender, liberation",
    ]
    static let houseNames = ["Self", "Resources", "Effort", "Home", "Creation", "Service", "The other", "Renewal", "Fortune", "Action", "Gains", "Release"]

    /// how the houses group: the groups a reader weighs before anything else
    static func houseKind(_ house: Int) -> String { houseClassLine(house) }

    static let elements = ["fire", "earth", "air", "water"], modes = ["movable", "fixed", "dual"]
    static let signSymbols = ["the ram", "the bull", "the pair", "the crab", "the lion", "the maiden", "the scales", "the scorpion", "the archer", "the sea-creature", "the water-bearer", "the fishes"]
    static func sign(_ sign: Int) -> String {
        let quality = ["starts things", "holds things steady", "adapts and joins"][sign % 3]
        return "\(signSymbols[sign].capitalized): a \(modes[sign % 3]) \(elements[sign % 4]) sign, one that \(quality)."
    }

    /// what a rising sign gives to body, temperament and approach, in plain words
    static let lagnaQualities = [
        "Mesha rising gives a direct, energetic and independent nature: quick to act, fond of a challenge and happiest leading the way; it learns patience over time.",
        "Vrishabha rising gives a steady, patient and practical nature: fond of comfort, beauty and security, slow to change course and very persistent once committed.",
        "Mithuna rising gives a curious, quick and talkative nature: good with words and ideas, interested in many things, and in need of variety to stay engaged.",
        "Karka rising gives a sensitive, caring and protective nature: closely tied to home and family, led by feeling, and strong in memory and intuition.",
        "Simha rising gives a warm, proud and generous nature: a natural presence, a wish to lead and to be recognised, and loyalty to those it takes under its wing.",
        "Kanya rising gives a careful, discerning and helpful nature: an eye for detail, a wish to improve things, and skill in analysis, health and practical service.",
        "Tula rising gives a gracious, fair-minded and sociable nature: a strong sense of balance and beauty, a gift for relationship, and a dislike of discord.",
        "Vrischika rising gives an intense, private and determined nature: strong will, deep feeling, a wish to get to the bottom of things and great staying power.",
        "Dhanu rising gives an optimistic, principled and freedom-loving nature: drawn to learning, travel, teaching and meaning, frank in speech and guided by belief.",
        "Makara rising gives a serious, disciplined and ambitious nature: patient, responsible, willing to work long for a result, and growing more at ease with age.",
        "Kumbha rising gives an independent, thoughtful and humane nature: drawn to ideas, groups and causes, original in outlook and steady in its convictions.",
        "Meena rising gives a gentle, imaginative and compassionate nature: intuitive, adaptable, drawn to the spiritual and the artistic, and in need of time apart to restore itself."]
    /// the direction the chart ruler gives to a life, by the house it stands in
    static let rulerDirection = [
        "life turns toward self-development, and a person makes their own way by their own character and effort.",
        "life turns toward building resources, family and values, with speech and what is earned and kept in the foreground.",
        "life turns toward one's own initiative: skills, writing and communication, courage, and the company of siblings and peers.",
        "life turns toward home, roots and inner contentment: property, family, the mother, and a settled private life.",
        "life turns toward creativity, learning and children: intelligence put to use, teaching, counsel and what one brings into being.",
        "life turns toward service and problem-solving: daily work, health, and growing strong by meeting obstacles and competition.",
        "life turns toward partnership and dealings with others: marriage, business, clients and the public.",
        "life turns toward depth and transformation: research, hidden matters, shared resources, and changes that remake a person.",
        "life turns toward meaning and good fortune: higher learning, teachers, belief, travel and the guidance of elders.",
        "life turns toward work in the world: career, responsibility, achievement and a visible public role.",
        "life turns toward gains and community: friends, networks, income and the fulfilment of long-held aims.",
        "life turns toward release and the inner life: retreat, foreign places, spiritual practice and service given without need of credit."]
    /// the character each nakshatra gives, in plain words
    static let nakQualities = [
        "quick, pioneering and eager to begin, with a healer's instinct to help", "strong-willed and creative, able to carry what is heavy and see it through", "sharp, direct and purifying, cutting to the truth and protecting what it cares for",
        "charming, fertile and fond of beauty, steadily growing what it values", "curious, gentle and searching, always looking for the next thing to learn", "intense in feeling and keen in mind, growing through upheavals that clear the air",
        "resilient and generous, returning to goodness after every difficulty", "nourishing, dutiful and caring, making whatever it tends grow", "penetrating, perceptive and strategic, holding on firmly, with deep insight when used well",
        "dignified and conscious of lineage, with natural authority and respect for tradition", "warm, affectionate and creative, with a love of enjoyment, rest, the arts and relationship", "reliable, helpful and generous, steady in friendship and true to agreements",
        "skilful, clever and resourceful, good with the hands and at making things happen", "artistic and striking, with an eye for design and a wish to create something beautiful", "independent, adaptable and self-made, moving freely and finding its own balance",
        "single-minded and determined, with the patience to reach a chosen goal", "devoted, loyal and cooperative, succeeding through friendship and often far from home", "protective, responsible and courageous, taking charge as the senior one",
        "searching and uncompromising, going to the root of a matter and uprooting what is false", "confident, persuasive and optimistic, with convictions that do not easily yield", "principled and enduring, winning lasting results through integrity",
        "attentive, a listener and learner, connecting people and passing knowledge on", "rhythmic, generous and ambitious, with a feel for music, timing and wealth", "independent, private and inquiring, with a healer's or scientist's turn of mind",
        "idealistic, intense and passionate about a cause, willing to be changed by it", "deep, wise and self-controlled, with a calm that comes from within", "kind, nourishing and protective, guiding others safely to where they are going"]

    /// each nakshatra's presiding deity and symbol
    static let nakshatras: [(deity: String, symbol: String)] = [
        ("the Ashwini Kumaras, physicians of the gods", "a horse's head"), ("Yama, lord of restraint", "the womb"), ("Agni, fire", "a blade or flame"),
        ("Brahma, the creator", "a cart"), ("Soma, the Moon", "a deer's head"), ("Rudra, the storm", "a teardrop"),
        ("Aditi, mother of the gods", "a quiver of arrows"), ("Brihaspati, teacher of the gods", "a flower, or a cow's udder"), ("the Nagas, serpents", "a coiled serpent"),
        ("the Pitris, the ancestors", "a throne"), ("Bhaga, giver of delight", "the front of a couch"), ("Aryaman, patron of bonds", "the back of a couch"),
        ("Savitar, the Sun as inspirer", "a hand"), ("Tvashtar, the divine craftsman", "a bright jewel"), ("Vayu, the wind", "a young shoot in the wind"),
        ("Indra and Agni together", "a triumphal arch"), ("Mitra, friendship", "a lotus, or a triumphal gateway"), ("Indra, chief of the gods", "an earring or umbrella"),
        ("Nirriti, dissolution", "a bundle of roots"), ("Apas, the waters", "a winnowing fan"), ("the Vishvedevas, the universal gods", "an elephant's tusk"),
        ("Vishnu, the preserver", "an ear, or three footprints"), ("the eight Vasus", "a drum"), ("Varuna, the cosmic waters", "an empty circle"),
        ("Aja Ekapada, the one-footed goat", "the front of a funeral cot"), ("Ahir Budhnya, serpent of the deep", "the back of a funeral cot"), ("Pushan, the nourisher", "a fish, or a drum that marks time"),
    ]
    static func nakshatra(_ index: Int) -> String { "Presided over by \(nakshatras[index].deity); its sign is \(nakshatras[index].symbol)." }

    static let balance = "These are factors a reader weighs against each other; no single one decides a matter. A chart describes conditions. What is made of them remains with the person."
}

/// Facts read off a chart that the teaching views share: who rules which house, who sits where, and what
/// supports or strains a graha.
extension Chart {
    static let signLords = ["Ma", "Ve", "Me", "Mo", "Su", "Me", "Ve", "Ma", "Ju", "Sa", "Sa", "Ju"]

    func house(ofSign sign: Int) -> Int { (sign - asc.sign + 12) % 12 + 1 }
    func sign(ofHouse house: Int) -> Int { (asc.sign + house - 1) % 12 }
    func lord(ofHouse house: Int) -> String { Chart.signLords[sign(ofHouse: house)] }
    func housesRuled(by code: String) -> [Int] { (1...12).filter { lord(ofHouse: $0) == code } }
    func occupants(ofHouse house: Int) -> [Graha] { grahas.filter { $0.sign == sign(ofHouse: house) } }

    static func ordinal(_ n: Int) -> String { "\(n)" + (n == 1 ? "st" : n == 2 ? "nd" : n == 3 ? "rd" : "th") }

    /// What speaks for a graha and what against, stated as facts of this chart.
    func factors(for g: Graha) -> (supports: [String], strains: [String]) {
        var supports: [String] = [], strains: [String] = []
        let house = house(ofSign: g.sign), index = grahas.prefix(7).firstIndex { $0.id == g.id }
        switch g.status {
        case "Exalt.": supports.append("Exalted in \(Names.rashi(g.sign))")
        case "Own": supports.append("In its own sign")
        case "Debil.": strains.append("Debilitated in \(Names.rashi(g.sign)): its good indications are disturbed and its difficult ones enhanced")
        default: if let line = regardLine(g) { if line.helps { supports.append(line.words) } else { strains.append(line.words) } }
        }
        let fine = finer(g)
        supports += fine.supports; strains += fine.strains
        let light = lightAndJoint(g)
        supports += light.supports; strains += light.strains
        if [1, 4, 7, 10].contains(house) { supports.append("In a kendra, the \(Chart.ordinal(house)) house") }
        else if [5, 9].contains(house) { supports.append("In a trikona, the \(Chart.ordinal(house)) house") }
        else if [6, 8, 12].contains(house) { strains.append("In a dusthana, the \(Chart.ordinal(house)): it works through \(house == 6 ? "service and effort, and it can bring loss" : house == 8 ? "renewal and surrender, and it can bring loss" : "release, surrender and loss")" + (g.status == "Own" ? "; in its own sign there, its matters are only slightly held back" : "")) }
        if [3, 6, 10, 11].contains(house) { supports.append("In an upachaya house: what it signifies " + (house < 10 ? "starts slowly and eases with time" : "is good from the outset and grows with time")) }
        if g.navamsa == g.sign { supports.append("Vargottama: the same sign in the navamsa") }
        // Light on Life calls Shadbala "a tried and true method" and uses it in its example charts, though it does not teach the arithmetic
        if let index {
            let ratio = strengthRatio(index)
            if ratio >= 1 { supports.append(String(format: "Shadbala %.2f times what is required", ratio)) } else { strains.append(String(format: "Shadbala %.2f of what is required", ratio)) }
        }
        if let standing = navamsaStanding(g) {
            if standing.helps { supports.append("In the navamsa: \(standing.word), in \(Names.rashi(g.navamsa))") }
            else { strains.append("In the navamsa: \(standing.word), in \(Names.rashi(g.navamsa)): its promise asks for inner work") }
        }
        if let hem = hemming(of: g.sign, except: g.id) {
            let names = hem.who.map { Names.lords[$0] ?? $0 }.joined(separator: ", ")
            if hem.helps { supports.append("Shubha-kartari: benefics on both sides (\(names))") } else { strains.append("Papa-kartari: malefics on both sides (\(names)), which Light on Life reads as less protection: what it gives can feel squeezed by competing demands; healthy limits and a steady routine protect it") }
        }
        if g.combust == true, g.id != "Mo" {
            var words = combustLead(g) + ": the outer matters of its houses ask more; its inner qualities are lit by the Sun"
            if let nearing = g.nearing { words += nearing ? ". It is still closing on the Sun, the heavier half of a combustion" : ". It is already drawing away from the Sun, the lighter half of a combustion" }
            let lift = g.status == "Exalt." ? "exalted" : g.status == "Own" ? "in its own sign" : g.navamsa == g.sign ? "vargottama" : nil
            if let lift { words += "; being \(lift), it carries the combustion better" }
            words += combustTail(g)
            strains.append(words)
        }
        if g.retro, !["Ra", "Ke"].contains(g.id) { supports.append(retroWords(g)) }
        if let line = dispositorLine(g) { if line.helps { supports.append(line.words) } else { strains.append(line.words) } }
        let company = companyLines(g)
        supports += company.supports; strains += company.strains
        return (supports, strains)
    }
}

/// One sentence of a chart's summary: what it says, and what it names that can be examined.
struct GlanceLine: Identifiable {
    let heading: String
    let words: String
    var signs: [Int] = []
    var grahas: [String] = []
    var workspace: String? = nil
    var pick: Pick? = nil
    var id: String { heading }
}

extension Lore {
    /// what a point of attention asks for, as its teachers put it constructively
}

extension Chart {
    /// The chart's main facts as plain sentences, for the moment `day`.
    func glance(day: Double, atBirth: Bool) -> [GlanceLine] {
        let seven = Array(grahas.prefix(7)), name = { (code: String) in Names.lords[code] ?? code }
        let placed = { (g: Graha) in "\(Names.rashi(g.sign)), the \(Chart.ordinal(self.house(ofSign: g.sign))) house" }
        let names = { (list: [Graha]) in list.map { name($0.id) }.joined(separator: ", ") }
        let lagnaLord = lord(ofHouse: 1)
        let ascNak = asc.nak_name
        var lines = [GlanceLine(heading: "The lagna", words: "\(Names.rashi(asc.sign)) rises, \(Lore.sign(asc.sign).lowercased()) The lagna is the sign that was rising in the east at birth: it describes the body, the temperament and the way a person meets the world. \(Lore.lagnaQualities[asc.sign]) The lagna's degree falls in the nakshatra \(ascNak), pada \(asc.pada), which adds its own colour: \(Lore.nakQualities[asc.nak]).",
                                signs: [asc.sign])]
        if let ruler = graha(lagnaLord) {
            let house = self.house(ofSign: ruler.sign)
            lines.append(GlanceLine(heading: "The chart ruler", words: "\(name(lagnaLord)), lord of the lagna, is the ruler of the whole chart: where it stands shows where life's energy naturally goes, and its condition shows how readily that path opens. It stands in \(placed(ruler)): \(Lore.rulerDirection[house - 1]) It is in the nakshatra \(ruler.nak_name), pada \(ruler.pada), so that direction is pursued in this manner: \(Lore.nakQualities[ruler.nak]).",
                                    signs: [ruler.sign], grahas: [lagnaLord]))
        }
        if let moon = graha("Mo") {
            lines.append(GlanceLine(heading: "The Moon", words: "The Moon is in \(placed(moon)), in the nakshatra \(moon.nak_name), pada \(moon.pada). The Moon shows the mind, the feelings and what brings comfort, and its nakshatra, the birth star, is the most personal mark in the chart. \(Lore.nakshatra(moon.nak)) \(moon.nak_name) gives the mind this character: \(Lore.nakQualities[moon.nak]).", signs: [moon.sign], grahas: ["Mo"]))
        }
        if let sun = graha("Su") {
            let waxing = self.day.tithi < 15
            let phase = waxing
                ? "The Moon was waxing, growing toward full: the birth fell on \(Names.tithi(self.day.tithi)). \(Lore.brightMoon()) A person does well by starting things and being seen."
                : "The Moon was waning, moving from full toward new: the birth fell on \(Names.tithi(self.day.tithi)). \(Lore.darkMoon()) A person does well by finishing, refining and letting go of what is no longer needed, and draws strength from quiet and time alone."
            lines.append(GlanceLine(heading: "The Sun", words: "The Sun is in \(placed(sun)). The Sun shows the sense of self, vitality and purpose. \(phase)", signs: [sun.sign], grahas: ["Su"]))
        }
        let high = seven.filter { $0.status == "Exalt." || $0.status == "Own" }, low = seven.filter { $0.status == "Debil." }
        let back = seven.filter(\.retro), burnt = seven.filter { $0.combust == true }
        let condition = [high.isEmpty ? nil : "In their own or exalted signs: \(names(high)).", low.isEmpty ? nil : "Debilitated, their good disturbed and their difficulties enhanced: \(names(low)).",
                         back.isEmpty ? nil : "Retrograde: \(names(back)).", burnt.isEmpty ? nil : "Combust, working inwardly: \(names(burnt)).",
                         high.isEmpty && low.isEmpty && back.isEmpty && burnt.isEmpty ? "None is exalted, in its own sign, debilitated, retrograde or combust." : nil].compactMap { $0 }.joined(separator: " ")
        var marked: [String] = []
        for g in high + low + back + burnt where !marked.contains(g.id) { marked.append(g.id) }
        lines.append(GlanceLine(heading: "Condition of the grahas", words: condition, grahas: marked))
        let ranked = seven.indices.sorted { strengthRatio($0) > strengthRatio($1) }
        if let first = ranked.first, let last = ranked.last {
            lines.append(GlanceLine(heading: "Strength", words: String(format: "By shadbala %@ is strongest at %.2f times what is required, and %@ has the most to build at %.2f.",
                                                                       name(seven[first].id), strengthRatio(first), name(seven[last].id), strengthRatio(last)),
                                    grahas: [seven[first].id, seven[last].id], workspace: "Strength"))
        }
        lines.append(GlanceLine(heading: "Yogas", words: yogas.isEmpty ? "None of the yogas the app knows is formed." : "\(yogas.count) \(yogas.count == 1 ? "yoga is" : "yogas are") formed in this chart.", workspace: "Yogas"))
        let running = Vimshottari.running(at: day, in: dasha, depth: 2)
        if running.count == 2 {
            let maha = running[0].lord, antar = running[1].lord, ruled = housesRuled(by: maha)
            let standing = graha(maha).map { " and stands in the \(Chart.ordinal(self.house(ofSign: $0.sign)))" } ?? ""
            lines.append(GlanceLine(heading: atBirth ? "The time at birth" : "The time under view",
                                    words: "The mahadasha of \(name(maha)) is running, with the antardasha of \(name(antar)). \(name(maha)) \(ruled.isEmpty ? "rules no house" : "rules the " + ruled.map(Chart.ordinal).joined(separator: " and "))\(standing). \(atBirth ? "This matters because the mahadasha is the chapter of life a person is born into: its lord sets the tone of the early years, and the houses it rules and stands in are the areas of life most active in them. Each later mahadasha hands the lead to another graha in the same way." : "This matters because the mahadasha lord sets the theme of the present chapter of life: the houses it rules and stands in are the areas most active now, and the antardasha lord shows what is in focus within it.")",
                                    grahas: [maha, antar], workspace: "Dasha", pick: .period(lords: [maha], start: running[0].start, end: running[0].end)))
        }
        let agreed = (1...12).map { ($0, limbs(ofHouse: $0).map(\.leaning)) }
        let firm = agreed.filter { $0.1.allSatisfy { $0 > 0 } }.map(\.0), asking = agreed.filter { $0.1.allSatisfy { $0 < 0 } }.map(\.0)
        let named = { (list: [Int]) in list.map { "\(Chart.ordinal($0)) (\(Lore.houseNames[$0 - 1].lowercased()))" }.joined(separator: ", ") }
        let both = [firm.isEmpty ? nil : "House, lord and karaka agree in support for the \(named(firm)).", asking.isEmpty ? nil : "\(firm.isEmpty ? "House, lord and karaka" : "They") agree in asking more for the \(named(asking))."].compactMap { $0 }
        let key = "Each house is an area of life, and it is judged by three things: the house itself, the graha that rules it, and its karaka, the graha with a natural tie to its matters. "
        let meanings = " Support means that area tends to come easily and can be relied on. Asking more means it does not come ready-made: it needs conscious attention, patience and repeated effort, and where that is given it becomes a real strength, often a more lasting one than what came easily. Mixed means the three do not agree, some helping and some holding back, so results there vary with the period that is running and with how the person handles it; most houses in most charts are mixed."
        lines.append(GlanceLine(heading: "Where the houses are firm", words: key + (both.isEmpty ? "No house has all three saying the same thing: each house reads as mixed." : both.joined(separator: " ") + " The other houses read as mixed.") + meanings, signs: (firm + asking).map { sign(ofHouse: $0) }, workspace: "Guide"))
        return lines
    }
}
