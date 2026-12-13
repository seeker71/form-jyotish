import SwiftUI

/// The five limbs of the birth day, read as Light on Life reads them: the weekday and the planetary hour take the
/// nature of their lords; the tithi is read by its fortnight and its joints; the karana and the soli-lunar yoga
/// are named; and a point at a gandanta, the joint of a water sign and a fire sign, is marked.
struct Limb5: Identifiable {
    let id: String
    let value: String
    let words: String
    var graha: String? = nil
}

extension Lore {
    static let weekdays = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    /// the order of the planetary hours, each hour passing to the next slower graha but two
    static let horaOrder = ["Su", "Ve", "Me", "Mo", "Sa", "Ju", "Ma"]
    /// the names of the 27 soli-lunar yogas in English
    static let yogaSense = ["supported", "fondness", "long-lived", "good fortune", "splendour", "large-cheeked", "virtuous", "determination", "spear", "cheek", "growth", "constant",
                            "beating", "thrilling", "diamond", "success", "calamity", "comfort", "obstruction", "auspicious", "accomplished", "amenable", "auspicious", "bright white",
                            "priest or god", "chief", "poor support"]
    /// what a birth under each of the 27 soli-lunar yogas is traditionally said to give, in a few plain words
    static let yogaBrief = ["prevailing over others and rivals, gaining property and wealth", "a well-liked nature, attractive to others, that enjoys life contentedly", "good health, long life and energy", "a comfortable, happy life full of opportunity",
                            "a lustrous body and bearing, and strong sensual appetites", "a difficult life with many obstacles and accidents; anger and a wish for revenge", "noble deeds, generosity and wealth", "enjoying the wealth, goods and partners of others, and their hospitality",
                            "a confrontational, contrary and quarrelsome temperament", "flawed morals and a troublesome personality", "intelligence and discernment; life improves steadily with age", "a steady character, able to concentrate and persist; wealth",
                            "a cruel streak, intent on harming others", "intelligence and delight in humour and merriment", "comfort with wealth, but lustful, unpredictable and forceful", "skill in several areas, and protecting and supporting others",
                            "sudden mishaps and reversals; a fickle, unreliable streak", "a love of ease and luxury; lazy and lustful", "many obstacles to progress; irritable and meddlesome", "honour from superiors and government; placid, learned, religious and wealthy",
                            "an accommodating, pleasant nature with an interest in ritual and spirituality", "good behaviour, polished manners and etiquette", "good fortune in health and standing", "a talkative, flighty, impatient and impulsive nature with a changeable mind",
                            "trustworthiness, ambition and good judgement", "an interest in learning; helpful and well off", "a critical, scheming nature; powerful and overwhelming"]
    /// what a birth under each karana is traditionally said to give
    static let karanaBrief = ["Bava": "an energetic, honest nature that begins things well", "Balava": "devotion to study and practice", "Kaulava": "a friendly, sociable nature, good with people",
                              "Taitila": "steadiness in love and at home, and a liking for comfort", "Gara": "a patient worker who perseveres, at ease with land and home", "Vanija": "a trader's sense: clever in exchange and dealing",
                              "Vishti": "a forceful, independent way of working; it asks for care in what is begun", "Shakuni": "sharp intuition and an interest in healing", "Chatushpada": "a practical, steady nature, at ease with animals and land",
                              "Naga": "depth, intensity and persistence", "Kimstughna": "a cheerful nature given to good works"]
    static let panchangaMethod = "The day is counted from sunrise to sunrise. The hours divide the day from sunrise to sunset into twelve and the night into twelve; the first hour belongs to the lord of the weekday. A reading from any one limb holds only where the rest of the chart says the same (Light on Life, chapter 7). Each limb is given with the moment it ends, on the clock of the place; the hour and a later day's rising sign are read for the place the card names."
    /// the five groups of tithis, as they are used in choosing a time: name, sense, what a time under it suits, how a birth under it is read
    static let tithiGroups: [(name: String, sense: String, suits: String, nature: String)] = [
        ("Nanda", "joy", "celebration, the arts and what gives delight", "a nature that seeks delight and shares it"),
        ("Bhadra", "wholesome", "work meant to last, and care for health and home", "a steady nature drawn to sound, lasting work"),
        ("Jaya", "victory", "effort, contest and getting past an obstacle", "a nature that meets effort and contest with resolve"),
        ("Rikta", "empty", "clearing, ending and letting go; new ventures are kept for another day", "a nature apt for clearing away and for doing without"),
        ("Purna", "full", "completing things, and glad occasions", "a nature drawn to completing and fulfilling")]
    /// the seven classes of nakshatras (Brihat Samhita 98, as Light on Life gives them): what a time under each suits, and what a graha there inclines to
    static let nakClasses: [(name: String, members: [Int], suits: String, inclines: String)] = [
        ("fixed (dhruva)", [3, 11, 20, 25], "what is meant to last: foundations, planting, vows, settling into a home", "to stability and permanence"),
        ("movable (chara)", [6, 14, 21, 22, 23], "travel, vehicles, and a change of place or work", "to movement and change"),
        ("sharp (tikshna)", [5, 8, 17, 18], "focused, arduous work that cuts through: ending what must end, facing a hard matter", "to intensity and sharp focus"),
        ("soft (mridu)", [4, 13, 16, 26], "friendship, the arts, clothes and ornaments, marriage and other glad ceremonies", "to ease, pleasure and gentleness"),
        ("mixed, sharp and soft", [2, 15], "everyday work, and tasks that need both force and care", "to a blend of sharpness and gentleness"),
        ("fierce (ugra)", [1, 9, 10, 19, 24], "work that needs force, such as clearing and taking down; gentle beginnings are kept for another day", "to forcefulness"),
        ("swift (kshipra)", [0, 7, 12], "trade, study, skilled craft, beginning a medicine, lending and repaying", "to quickness in learning and doing")]
}

extension Chart {
    private func called(_ code: String) -> String { Names.lords[code] ?? code }

    /// the weekday counted from sunrise (0 is Sunday) and the lord of the planetary hour at birth
    func varaAndHora(zoneHours: Double) -> (weekday: Int, hora: String)? {
        guard let rise = day.sunrise, let set = day.sunset else { return nil }
        let before = jd < rise
        guard let start = before ? day.sunrise_before : rise else { return nil }
        let weekday = Int(floor(start + zoneHours / 24 + 1.5)) % 7
        // the hour: day hours from sunrise to sunset, night hours from sunset to the next sunrise
        let lastSet = before ? set - 1 : set, nextRise = before ? rise : (day.sunrise_after ?? rise + 1)
        let hour: Int
        if jd < lastSet { hour = min(11, Int((jd - start) / ((lastSet - start) / 12))) }
        else { hour = 12 + min(11, Int((jd - lastSet) / ((nextRise - lastSet) / 12))) }
        let first = Lore.horaOrder.firstIndex(of: Names.weekdayLords[weekday]) ?? 0
        return (weekday, Lore.horaOrder[(first + hour) % 7])
    }

    /// a point within 3°20′ of the joint between a water sign and a fire sign
    static func gandanta(sign: Int, deg: Double) -> Bool {
        ([3, 7, 11].contains(sign) && deg >= 30 - 10.0 / 3) || ([0, 4, 8].contains(sign) && deg < 10.0 / 3)
    }

    /// the points of the chart standing at a gandanta
    var gandantaPoints: [String] {
        (Chart.gandanta(sign: asc.sign, deg: asc.deg) ? ["the lagna"] : []) + grahas.filter { Chart.gandanta(sign: $0.sign, deg: $0.deg) }.map { called($0.id) }
    }

    private func standing(_ code: String, birth: Bool = false) -> String {
        guard let g = graha(code) else { return "" }
        let ruled = housesRuled(by: code), w = factors(for: g)
        return "In \(birth ? "the birth" : "this") chart \(["Su", "Mo"].contains(code) ? "the " : "")\(called(code)) \(ruled.isEmpty ? "rules no sign" : "rules the \(ruled.map(Chart.ordinal).joined(separator: " and "))") and stands in the \(Chart.ordinal(house(ofSign: g.sign))); " + Chart.weighed(w.supports.count, w.strains.count)
    }

    /// the five limbs of the day, with the hour lord and the gandanta mark. Read on a birth chart it speaks of the
    /// birth; read on a later sky with `natal` given, it speaks of that day and weighs the time lords in the birth chart.
    func panchanga(zoneHours: Double, natal: Chart? = nil, place: String? = nil) -> [Limb5] {
        var limbs: [Limb5] = []
        let base = natal ?? self, later = natal != nil
        let until = { (end: Double?) -> String in
            guard let end else { return "" }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.timeZone = TimeZone(secondsFromGMT: Int((zoneHours * 3600).rounded())); formatter.dateFormat = "EEE HH:mm"
            return ", until " + formatter.string(from: Names.date(julianDay: end))
        }
        // Saravali 7.5-7: a house's matters are helped under the rising sign, weekday and hour of its lord
        let serves = { (code: String, share: String) -> String in
            let ruled = base.housesRuled(by: code)
            guard later, !ruled.isEmpty else { return "" }
            return " Saravali 7 reads work begun for the matters of the \(ruled.map(Chart.ordinal).joined(separator: " and ")) house\(ruled.count > 1 ? "s" : ""), which it rules in the birth chart, as helped \(share)."
        }
        if let (weekday, hora) = varaAndHora(zoneHours: zoneHours) {
            let lord = Names.weekdayLords[weekday]
            limbs.append(Limb5(id: "Vara", value: "\(Lore.weekdays[weekday]), counted from sunrise: the day of \(["Su", "Mo"].contains(lord) ? "the " : "")\(called(lord))", words: "A day takes the nature of its lord. \(base.standing(lord, birth: later))" + serves(lord, "on its weekday, by three quarters"), graha: lord))
            limbs.append(Limb5(id: "Hora", value: "The hour of \(["Su", "Mo"].contains(hora) ? "the " : "")\(called(hora))", words: "The planetary hour is the finest of the time lords. The houses its lord rules and stands in are read as matters close to hand. \(base.standing(hora, birth: later))" + serves(hora, "in its hour, in full"), graha: hora))
            if later {
                let lord = Chart.signLords[asc.sign]
                limbs.append(Limb5(id: "Lagna", value: "\(Names.rashi(asc.sign)) rising, the sign of \(["Su", "Mo"].contains(lord) ? "the " : "")\(called(lord))", words: "The sign rising at \(place ?? "the birth place"); it changes about every two hours." + serves(lord, "under its rising sign") + " " + base.standing(lord, birth: true), graha: lord))
            }
        }
        if let sun = graha("Su"), let moon = graha("Mo") {
            let apart = (moon.lon - sun.lon + 360).truncatingRemainder(dividingBy: 360), within = apart / 12 - Double(self.day.tithi)
            let number = self.day.tithi % 15 + 1, waxing = self.day.tithi < 15
            let hoursLeft = (1 - within) * 12 / max(0.1, moon.speed - sun.speed) * 24
            var words = later ? (waxing ? "The bright fortnight: the waxing Moon is read as favouring what is begun for growth." : "The dark fortnight: the waning Moon is read as favouring completion, clearing and inner work.")
                      : waxing ? "A birth in the bright fortnight: the waxing Moon is read as growth and plenty, and what the chart shows tends to improve with time."
                               : "A birth in the dark fortnight: the waning Moon is read as completion and turning inward; what the chart shows is consolidated more than expanded."
            words += " The \(later ? "moment falls" : "birth fell") \(Int((within * 100).rounded())) percent of the way through the tithi."
            let group = Lore.tithiGroups[(self.day.tithi % 15) % 5]
            words += self.day.tithi == 29 ? " Amavasya, the new Moon, is given to the ancestors and to inner work\(later ? "; outer beginnings wait for the waxing Moon" : "")."
                : " The \(Chart.ordinal(number)) is a \(group.name) tithi (\"\(group.sense)\"): \(later ? "a time under it suits \(group.suits)" : "a birth under it is read as \(group.nature)")."
            if [5, 10, 15].contains(number), hoursLeft < 0.8 { words += " It fell in the last 48 minutes of this tithi, a joint Parashara marks for rites of pacification." }
            if self.day.tithi == 28, !later {
                let sixth = min(5, Int(within * 6))
                words += sixth == 0 ? " Parashara reads the first sixth of the Krishna Chaturdashi, where this birth fell, as auspicious."
                                    : " Parashara reads the Krishna Chaturdashi by sixths; this birth fell in the \(Chart.ordinal(sixth + 1)), which he marks for rites and for care of \(["", "the father", "the mother", "the mother's brother", "the family", "one's own health and means"][sixth])."
            }
            limbs.append(Limb5(id: "Tithi", value: Names.tithi(self.day.tithi) + until(self.day.tithi_end), words: words))
        }
        let karana = Names.karana(self.day.karana), fixed = ["Shakuni", "Chatushpada", "Naga", "Kimstughna"].contains(karana)
        limbs.append(Limb5(id: "Karana", value: karana + until(self.day.karana_end), words: fixed ? "One of the four fixed karanas, which are read as asking for care in what is begun under them."
            : karana == "Vishti" ? "Vishti, also called Bhadra, is the one movable karana read as asking for care in what is begun under it." : "One of the movable karanas, read as favourable for what is begun. Karanas weigh more in choosing a time than in reading a birth."))
        let yoga = self.day.yoga
        limbs.append(Limb5(id: "Yoga", value: "\(Names.yogas[yoga]) (\(Lore.yogaSense[yoga]))" + until(self.day.yoga_end), words: "The \(Chart.ordinal(yoga + 1)) of the 27 yogas made by adding the longitudes of the Sun and the Moon: it speaks of how the two lights work together."))
        if let moon = graha("Mo") {
            let passing = natal.flatMap { birth in birth.graha("Mo").map { " The Moon is passing the \(Chart.ordinal(birth.house(ofSign: moon.sign))) house from the lagna and the \(Chart.ordinal((moon.sign - $0.sign + 12) % 12 + 1)) from the birth Moon." } } ?? ""
            limbs.append(Limb5(id: "Nakshatra", value: "\(moon.nak_name), pada \(moon.pada)" + until(self.day.nak_end), words: Lore.nakshatra(moon.nak) + (Lore.nakClasses.first { $0.members.contains(moon.nak) }.map { " It is a \($0.name) nakshatra: \(later ? "a time under it suits \($0.suits)" : "the Moon there inclines \($0.inclines)") (Brihat Samhita 98)." } ?? "") + passing, graha: "Mo"))
        }
        let joints = gandantaPoints
        limbs.append(Limb5(id: "Gandanta", value: joints.isEmpty ? "No point stands at a gandanta" : joints.joined(separator: ", "),
                           words: joints.isEmpty ? "A gandanta is the last 3°20′ of Karka (Cancer), Vrischika (Scorpio) and Meena (Pisces) and the first 3°20′ of Mesha (Aries), Simha (Leo) and Dhanu (Sagittarius), where a sign and a nakshatra end together."
                                                 : "A gandanta is the joint where a water sign and a nakshatra end together and a fire sign begins. Light on Life reads a graha there as very weak, indicating major problems in life unless it is strengthened by appropriate remedies."))
        return limbs
    }

    /// what the book adds to a point of attention: when Kuja dosha is lightened, how a Kala-sarpa lies, when raja yogas are broken
    func yogaConditions(_ yoga: Yoga) -> String? {
        if yoga.name.hasPrefix("Kuja dosha"), let mars = graha("Ma") {
            var eased: [String] = []
            if mars.status == "Own" || mars.status == "Exalt." { eased.append("Mars is \(mars.status == "Own" ? "in its own sign" : "exalted"), which greatly lightens it") }
            if graha("Mo")?.sign == mars.sign { eased.append("the Moon stands with Mars, which cancels it") }
            let counts = yogas.filter { $0.name.hasPrefix("Kuja dosha") }.count
            return "\(eased.isEmpty ? "None of the conditions in the chart that lighten it is met" : eased.joined(separator: ", and ").prefix(1).uppercased() + eased.joined(separator: ", and ").dropFirst()). It is counted from \(counts) of the three points (lagna, Moon, Venus); it is read as spent once Mars matures at 28, and as balanced by a partner whose chart carries the same. About half of all charts carry it from each point."
        }
        if yoga.name == "Kala-sarpa yoga", let rahu = graha("Ra"), let ketu = graha("Ke") {
            let towardRahu = grahas.prefix(7).allSatisfy { ($0.lon - ketu.lon + 360).truncatingRemainder(dividingBy: 360) < 180 }
            let hosts = Array(Set([Chart.signLords[rahu.sign], Chart.signLords[ketu.sign]])).sorted()
            let with = grahas.prefix(7).filter { $0.sign == rahu.sign || $0.sign == ketu.sign }.map(\.id)
            let focus = Array(Set([house(ofSign: rahu.sign), house(ofSign: ketu.sign)] + hosts.flatMap { housesRuled(by: $0) } + with.flatMap { housesRuled(by: $0) })).sorted()
            return "\(towardRahu ? "All seven move toward Rahu (anuloma), the form read as the lighter" : "All seven move toward Ketu (viloma), the form read as giving gain with strain beside it"). Its matters gather in the houses the nodes stand in, those their sign lords rule, and those ruled by a graha standing with a node: the \(focus.map(Chart.ordinal).joined(separator: ", ")). No classical text names this yoga, and those that describe it do not agree on its result."
        }
        return nil
    }

    /// Saravali 39's breaker of raja yogas, the one Light on Life gives as its example
    var rajaBhanga: String? {
        let fallen = ["Su", "Ma", "Ju", "Sa"].compactMap { graha($0) }.filter { $0.status == "Debil." }
        guard fallen.count >= 2, fallen.contains(where: { $0.sign == asc.sign }), graha("Mo")?.sign == 7 else { return nil }
        return "Two of the Sun, Mars, Jupiter and Saturn are debilitated (\(fallen.map { called($0.id) }.joined(separator: ", "))), one of them in the lagna, with the Moon in Vrischika (Scorpio): Saravali 39 reads this as breaking the chart's raja yogas, so their promise is read as coming through one's own effort."
    }
}

/// The five limbs of the birth day.
struct PanchangaCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart
    /// the birth chart, when `chart` is a later sky
    var natal: Chart? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ForEach(chart.panchanga(zoneHours: natal == nil ? (store.birth?.zoneHours ?? 0) : Double(store.skyZone.secondsFromGMT(for: Names.date(julianDay: chart.jd))) / 3600, natal: natal, place: natal == nil ? nil : store.skyPlace)) { limb in
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 8) {
                        Text(limb.id).foregroundStyle(.secondary).frame(width: 84, alignment: .leading).help(Help.term(limb.id) ?? "")
                        Text(limb.value).fontWeight(.medium)
                        if let code = limb.graha { Button(Names.lords[code] ?? code) { store.pick = .graha(code) }.buttonStyle(.bordered).controlSize(.small).tint(Tint.graha(code)) }
                    }
                    Text(limb.words).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.leading, 92)
                }
            }
            if store.showHelp { Text(Lore.panchangaMethod).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            Text(Lore.balance).font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The five limbs of the day the desk stands at, weighed in the birth chart: the ground for choosing a time.
struct DayNowCard: View {
    @EnvironmentObject var store: Store
    let natal: Chart
    @State private var name = ""

    var body: some View {
        if let sky = store.sky {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("Read for").foregroundStyle(.secondary)
                    Text(store.skyPlace).fontWeight(.medium)
                    TextField("where you are now", text: $name).textFieldStyle(.roundedBorder).frame(width: 190).onSubmit { store.lookUpHere(name); name = "" }
                    Button("Look up") { store.lookUpHere(name); name = "" }.controlSize(.small).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .help("Sends the place name to Apple's geocoder and reads the later sky from there: sunrise, the hour and the rising sign follow, here and on every transit card.")
                    if store.here != nil { Button("Birth place") { store.here = nil }.controlSize(.small) }
                }
                PanchangaCard(chart: sky, natal: natal)
            }
        } else {
            HStack {
                Text("The desk stands at the birth; the birth day's limbs are in the Panchanga card.").foregroundStyle(.secondary)
                Button("Go to now") { store.goNow() }.controlSize(.small)
            }
        }
    }
}

extension Report {
    func panchangaPage(_ number: Int) -> AnyView { limbsPage(number, heading: "The Five Limbs of the Birth Day", limbs: chart.panchanga(zoneHours: birth.zoneHours ?? 0)) }
    /// the limbs of the day of the report, weighed in the birth chart
    func dayPage(_ sky: Chart) -> (Int) -> AnyView {
        { number in self.limbsPage(number, heading: "The Five Limbs of the Day of This Report", limbs: sky.panchanga(zoneHours: Double((self.transitZone ?? self.zone).secondsFromGMT(for: Names.date(julianDay: sky.jd))) / 3600, natal: self.chart, place: self.transitPlace)) }
    }
    func limbsPage(_ number: Int, heading: String, limbs: [Limb5]) -> AnyView {
        page(number, title: "Panchanga") {
            title(heading, y: 76)
            rule(x: 65, y: 95, width: 468)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(limbs) { limb in
                    VStack(alignment: .leading, spacing: 1) {
                        (Text(limb.id + ".  ").bold().foregroundColor(Ink.gold) + Text(limb.value).bold()).font(Ink.times(11))
                        Text(limb.words).font(Ink.times(10.4)).fixedSize(horizontal: false, vertical: true)
                    }
                }
                Text(Lore.panchangaMethod + " " + Lore.balance).font(Ink.times(9.6)).italic().fixedSize(horizontal: false, vertical: true).padding(.top, 4)
            }
            .fitted(from: 106)
        }
    }
}
