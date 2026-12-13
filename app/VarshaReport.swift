import SwiftUI

/// The Varshaphala as a printed report: the year's particulars beside the birth's, both charts, the Tajika
/// strengths and office-bearers, and the year read in plain words: its lord, the Muntha, the Mudda dasha period
/// by period, and the slow transits from the birth Moon.
@MainActor
struct VarshaReport {
    let birth: Birth
    let varsha: Varsha
    /// the sky's dated events over the year, from the engine: the sign changes of the slow grahas are read from them
    let transits: [TransitEvent]

    private var natal: Report { Report(birth: birth, chart: varsha.natal) }
    private var zone: TimeZone { birth.timeZone ?? TimeZone(secondsFromGMT: 0)! }
    private var returnMoment: Date { Names.date(julianDay: varsha.year.jd) }
    /// the return written as a birth, so the same pages that draw a birth chart draw the year's
    private var yearBirth: Birth {
        var b = birth
        b.date = natal.text(returnMoment, "yyyy-MM-dd")
        b.time = natal.text(returnMoment, "HH:mm:ss")
        return b
    }
    private var yearReport: Report {
        Report(birth: yearBirth, chart: varsha.year, chartTitle: "Varshaphala Chart", extraMarks: [(code: "Mun", sign: varsha.munthaSign)])
    }
    private var span: String {
        let from = natal.text(returnMoment, "yyyy"), to = natal.text(Names.date(julianDay: varsha.year.jd + Varsha.length), "yyyy")
        return "\(from)–\(to)"
    }
    private func name(_ code: String) -> String { Names.lords[code] ?? code }
    private func day(_ jd: Double) -> String { natal.text(Names.date(julianDay: jd), "d MMM yyyy") }

    // MARK: text pages

    /// a heading with its paragraphs: what the text pages are made of
    struct Block { var head: String; var lines: [String]; var bullets = false; var rows: [[String]] = []; var linesFirst = 0 }
    private static let rowWidths: [CGFloat] = [216, 96, 40, 100]

    private func lineCount(_ words: String, perLine: Int) -> Int { max(1, Int((Double(words.count) / Double(perLine)).rounded(.up))) }
    private func height(_ block: Block) -> Int { 2 + (block.rows.isEmpty ? 0 : block.rows.count + 2) + block.lines.reduce(0) { $0 + lineCount($1, perLine: block.bullets ? 88 : 92) } }

    /// the blocks laid over as many pages as they need, each page filled as far as it goes
    private func paged(_ blocks: [Block], capacity: Int = 44) -> [[Block]] {
        var pages: [[Block]] = [[]], used = 0
        for block in blocks {
            let need = height(block)
            if used + need > capacity, !pages[pages.count - 1].isEmpty { pages.append([]); used = 0 }
            pages[pages.count - 1].append(block)
            used += need
        }
        return pages.filter { !$0.isEmpty }
    }

    private func textPage(_ number: Int, header: String, title: String, intro: String?, blocks: [Block]) -> AnyView {
        natal.page(number, title: header) {
            natal.title(title, y: 76)
            natal.rule(x: 65, y: 95, width: 468)
            VStack(alignment: .leading, spacing: 8) {
                if let intro { Text(intro).font(Ink.times(10.2)).italic().fixedSize(horizontal: false, vertical: true) }
                ForEach(blocks.indices, id: \.self) { index in
                    let block = blocks[index]
                    VStack(alignment: .leading, spacing: 3) {
                        Text(block.head).font(Ink.times(12)).bold().foregroundColor(Ink.gold).fixedSize(horizontal: false, vertical: true)
                        ForEach(0..<min(block.linesFirst, block.lines.count), id: \.self) { line in
                            Text(block.lines[line]).font(Ink.times(10.8)).fixedSize(horizontal: false, vertical: true)
                        }
                        if !block.rows.isEmpty {
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(block.rows.indices, id: \.self) { row in
                                    tableRow(block.rows[row], widths: VarshaReport.rowWidths, bold: row == 0)
                                        .padding(.vertical, 1).background(row == 0 ? Ink.champagne.opacity(0.25) : Color.clear)
                                }
                            }
                            .padding(.vertical, 3)
                        }
                        ForEach(block.lines.indices.filter { $0 >= block.linesFirst }, id: \.self) { line in
                            Text((block.bullets ? "–  " : "") + block.lines[line]).font(Ink.times(10.8)).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .fitted(from: 106)
        }
    }

    private func textPages(header: String, title: String, intro: String?, blocks: [Block]) -> [(Int) -> AnyView] {
        let pages = paged(blocks)
        return pages.indices.map { index in
            { number in self.textPage(number, header: header, title: pages.count > 1 ? "\(title) (\(index + 1) of \(pages.count))" : title, intro: index == 0 ? intro : nil, blocks: pages[index]) }
        }
    }

    // MARK: cover and particulars

    private var cover: AnyView {
        AnyView(
            ZStack(alignment: .topLeading) {
                Color.white
                OmSeal().frame(width: 54, height: 54).at(279, 150)
                Text(natal.name).font(Ink.times(24)).foregroundColor(Ink.gold).centred(from: 0, to: 612, y: 230)
                Text("Varshaphala").font(Ink.times(30)).foregroundColor(Ink.gold).centred(from: 0, to: 612, y: 268)
                Text("The year ahead, \(span)").font(Ink.times(16)).centred(from: 0, to: 612, y: 312)
                Text("Completed year \(varsha.age) • Running year \(varsha.age + 1)").font(Ink.times(13)).centred(from: 0, to: 612, y: 340)
                Text("The Sun returns on \(natal.text(returnMoment, "EEEE, d MMMM yyyy")) at \(natal.text(returnMoment, "HH:mm:ss")) hrs, \(birth.place)")
                    .font(Ink.times(11.5)).centred(from: 0, to: 612, y: 372)
                Text("Sol Vedic • Processed on \(natal.text(Date(), "d MMMM yyyy", zone: .current))").font(Ink.times(10)).centred(from: 0, to: 612, y: 744)
            }
            .frame(width: 612, height: 792).foregroundColor(.black).environment(\.colorScheme, .light)
        )
    }

    private func column(_ report: Report, first: Bool = false) -> [(String, String, Bool)] {
        let chart = report.chart, moon = chart.graha("Mo")
        let lord = { (sign: Int) in self.name(Chart.signLords[sign]) }
        var rows: [(String, String, Bool)] = [
            ("Date", report.text(report.moment, "d MMMM yyyy"), true), ("Day", report.text(report.moment, "EEEE"), false),
            ("Time", report.text(report.moment, "HH:mm:ss") + " hrs", true), ("Place", birth.place.isEmpty ? "not named" : String(birth.place.split(separator: ",").first ?? ""), false),
            ("Latitude", report.angle(birth.latitude, "N", "S"), false), ("Longitude", report.angle(birth.longitude, "E", "W"), false),
            ("Ayanamsha", "-" + Names.colons(chart.ayanamsa) + " " + (Names.ayanamsas[chart.ayanamsa_mode] ?? chart.ayanamsa_mode), false),
            ("Sunrise", report.clock(chart.day.sunrise), false), ("Sunset", report.clock(chart.day.sunset), false), ("", "", false),
            ("Lagna", Names.rashi(chart.asc.sign), true), ("Lagna lord", lord(chart.asc.sign), false),
        ]
        if let moon {
            rows += [(first ? "Rashi (constellation)" : "Rashi (Moon's sign)", Names.rashi(moon.sign), true), ("Rashi lord", lord(moon.sign), false),
                     ("Nakshatra", moon.nak_name, true), ("Nakshatra lord", name(moon.nak_lord), false), ("Pada", "\(moon.pada)", false)]
        }
        rows += [("Yoga", Names.yogas[chart.day.yoga], false), ("Tithi", Names.tithi(chart.day.tithi), false),
                 ("Karana", Names.karana(chart.day.karana), false), ("Sunsign (Western)", Names.signsWestern[Int(chart.sun_tropical / 30) % 12], false)]
        return rows
    }

    private func particulars(_ number: Int) -> AnyView {
        let born = column(natal, first: true), year = column(yearReport)
        return natal.page(number, title: "Varshaphala") {
            natal.title("Varshaphala for \(span) • Completed year \(varsha.age) • Running year \(varsha.age + 1)", y: 76)
            natal.heading("Birth Details", from: 66, to: 284, y: 104)
            natal.facts(born, x: 72, y: 132, labelWidth: 96, valueWidth: 108)
            Rectangle().fill(Ink.champagne).frame(width: 0.7, height: 330).at(299, 122)
            natal.heading("Varshaphala Details", from: 310, to: 532, y: 104)
            natal.facts(year, x: 316, y: 132, labelWidth: 96, valueWidth: 108)
            Text("Balance of dasha at birth: \(natal.dashaAtBirth.balance)").font(Ink.times(11)).at(72, 452)
            Text("The Varshaphala is cast for the true solar return: the moment the Sun comes back to the exact place among the stars that it held at birth, seen from the birth place. The year runs from that moment to the next return.")
                .font(Ink.times(9.5)).italic().frame(width: 216, alignment: .leading).at(316, 452)
        }
    }

    // MARK: strengths

    private func tableRow(_ cells: [String], widths: [CGFloat], bold: Bool = false, tints: [Color?] = []) -> some View {
        HStack(spacing: 0) {
            ForEach(cells.indices, id: \.self) { index in
                Text(cells[index]).foregroundColor(index < tints.count ? (tints[index] ?? .black) : .black)
                    .frame(width: widths[index], alignment: index == 0 ? .leading : .trailing)
            }
        }
        .font(Ink.times(11)).fontWeight(bold ? .bold : .regular).frame(height: 15)
    }

    private func strengthPage(_ number: Int) -> AnyView {
        let seven = Varsha.seven, widths: [CGFloat] = [134] + [CGFloat](repeating: 46, count: 7)
        let heads = [""] + seven.map(name), tints: [Color?] = [nil] + seven.map { Ink.graha($0) }
        let harsha = seven.map { varsha.harsha($0) }, pancha = seven.map { varsha.pancha($0) }
        let harshaNames = ["Place of joy", "Own or exalted sign", "By gender of bhava (house)", "By day or night"]
        let panchaNames = ["Sign (of 30)", "Exaltation (of 20)", "Hadda (of 15)", "Drekkana (of 10)", "Navamsha (of 5)"]
        let officers = varsha.officers, lord = varsha.yearLord
        let facts: [(String, String, Bool)] = [
            ("Year lord", name(lord.code), true), ("Muntha in sign", Names.rashi(varsha.munthaSign) + " " + Names.colons(varsha.natal.asc.deg), false),
            ("Muntha in house", "\(varsha.munthaHouse)", false), ("Muntha lord", name(varsha.munthesh), false),
            ("Muntha lord in house", "\(varsha.house(of: varsha.munthesh))", false),
            ("Year begins", varsha.night ? "by night" : "by day", false),
        ]
        return natal.page(number, title: "Planetary Strength") {
            natal.title("Harsha Bala", y: 76)
            natal.band(x: 65, y: 98, width: 468, height: 18)
            tableRow(heads, widths: widths, bold: true, tints: tints).at(72, 100)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(0..<4, id: \.self) { row in tableRow([harshaNames[row]] + harsha.map { "\($0[row])" }, widths: widths) }
                Rectangle().fill(Ink.champagne).frame(width: 456, height: 0.5).padding(.vertical, 2)
                tableRow(["Total"] + harsha.map { "\($0.reduce(0, +))" }, widths: widths, bold: true)
            }
            .at(72, 120)

            natal.title("Pancha-vargiya Bala", y: 216)
            natal.band(x: 65, y: 238, width: 468, height: 18)
            tableRow(heads, widths: widths, bold: true, tints: tints).at(72, 240)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(0..<5, id: \.self) { row in tableRow([panchaNames[row]] + pancha.map { String(format: "%.2f", $0[row]) }, widths: widths) }
                Rectangle().fill(Ink.champagne).frame(width: 456, height: 0.5).padding(.vertical, 2)
                tableRow(["Total (of 20)"] + seven.map { String(format: "%.2f", varsha.strength($0)) }, widths: widths, bold: true)
            }
            .at(72, 260)

            natal.title("Panchadhikari: the five office-bearers", y: 372)
            natal.band(x: 140, y: 394, width: 320, height: 18)
            tableRow(["Office", "Graha (planet)", "Strength"], widths: [150, 80, 80], bold: true).at(146, 396)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(officers.indices, id: \.self) { index in
                    tableRow([officers[index].office, name(officers[index].code), String(format: "%.2f", varsha.strength(officers[index].code))],
                             widths: [150, 80, 80], tints: [nil, Ink.graha(officers[index].code), nil])
                }
            }
            .at(146, 416)

            natal.title("Varshesha and Muntha", y: 510)
            natal.facts(facts, x: 190, y: 536, labelWidth: 130)
            Text(lord.why).font(Ink.times(9.8)).italic().fixedSize(horizontal: false, vertical: true).frame(width: 440, alignment: .leading).at(86, 628)
            Text("Harsha Bala gives five points for each of four comforts a graha may have in the year's chart. Pancha-vargiya Bala weighs it by sign, exaltation, hadda, drekkana and navamsha, and takes a quarter of the sum: 10 or more is strong, 5 to 10 moderate, under 5 weak.")
                .font(Ink.times(9.8)).italic().fixedSize(horizontal: false, vertical: true).frame(width: 440, alignment: .leading).at(86, 668)
        }
    }

    // MARK: the year read

    /// the stays of Jupiter, Saturn, Rahu and Ketu in each sign over the year, in the order they begin
    private var stays: [(code: String, sign: Int, start: Double, end: Double)] {
        let begin = varsha.year.jd, close = begin + Varsha.length
        var stays: [(code: String, sign: Int, start: Double, end: Double)] = []
        for code in ["Ju", "Sa", "Ra"] {
            guard let now = varsha.graha(code) else { continue }
            var sign = now.sign, from = begin
            for event in transits where event.kind == "ingress" && event.graha == code && event.jd > begin && event.jd < close {
                stays.append((code, sign, from, event.jd))
                sign = event.sign ?? sign; from = event.jd
            }
            stays.append((code, sign, from, close))
        }
        stays += stays.filter { $0.code == "Ra" }.map { ("Ke", ($0.sign + 6) % 12, $0.start, $0.end) }
        return stays.sorted { $0.start != $1.start ? $0.start < $1.start : $0.code < $1.code }
    }
    private func dates(_ start: Double, _ end: Double) -> String {
        let begin = varsha.year.jd, close = begin + Varsha.length
        if start <= begin && end >= close { return "for the whole year" }
        return start <= begin ? "until \(day(end))" : end >= close ? "from \(day(start))" : "from \(day(start)) to \(day(end))"
    }
    /// the heavy passages over the birth Moon this year, each with the dates it holds
    private var passages: [String] {
        guard let moon = varsha.natal.graha("Mo") else { return [] }
        return stays.compactMap { stay in
            Varsha.heavy(stay.code, fromMoon: (stay.sign - moon.sign + 12) % 12 + 1).map { "\($0) (\(dates(stay.start, stay.end)))" }
        }
    }

    /// the Vimshottari periods the year runs inside: the annual chart is always weighed against them
    private var dashaNote: String {
        let chart = varsha.natal, begin = varsha.year.jd, close = begin + Varsha.length
        let running = Vimshottari.running(at: begin, in: chart.dasha, depth: 2)
        guard let maha = running.first else { return "" }
        var note = "Note: always weigh this annual chart against your active \(name(maha.lord)) Mahadasha"
        if running.count > 1 { note += " and \(name(running[1].lord)) Antardasha (to \(day(running[1].end)))" }
        note += "."
        let later = Vimshottari.running(at: min(close - 1, (running.count > 1 ? running[1].end : maha.end) + 1), in: chart.dasha, depth: 2)
        if running.count > 1, running[1].end < close, later.count > 1 {
            note += later[0].lord != maha.lord ? " During the year the \(name(later[0].lord)) Mahadasha begins, with the \(name(later[1].lord)) Antardasha."
                : " The \(name(later[1].lord)) Antardasha follows within the year."
        }
        if let g = chart.graha(maha.lord) {
            let house = chart.house(ofSign: g.sign)
            var hard: [String] = []
            if g.status == "Debil." { hard.append("debilitated") }
            if g.combust == true, maha.lord != "Mo", maha.lord != "Su" { hard.append("combust") }
            if [6, 8, 12].contains(house) { hard.append("in the \(Chart.ordinal(house)) house") }
            note += hard.isEmpty
                ? " The Mahadasha is the main chapter of life and the annual chart is one page within it: the year can only bring what that chapter allows."
                : " In your birth chart \(name(maha.lord)) is \(hard.joined(separator: " and ")), which makes this a demanding main period, so even a moderate annual chart can feel intense while it runs."
        }
        return note
    }

    private var yogaBlock: Block {
        let chiefs = varsha.chiefs, links = varsha.links
        let label = { (code: String) in "\(self.name(code)) (\((chiefs.first { $0.code == code }?.roles ?? "").replacingOccurrences(of: " lord", with: "").replacingOccurrences(of: " and ", with: ", ")))" }
        var lines = ["Three grahas steer the year: the lord of the year's rising sign (you and your own efforts), the lord of the year (the year's main theme) and the lord of the Muntha (where the year's attention gathers). This section asks one simple question of each pair: are they moving toward each other, or away?",
                     "When two are closing in on each other, what they promise together tends to happen; the tradition calls this Ithasala. When they have already met and are moving apart, the chance has passed; this is Easarapha. When they are too far apart, or stand where they cannot see each other, they simply do not help each other this year."]
        if links.isEmpty {
            lines.append("This year \(name(chiefs.first?.code ?? "")) holds all three roles, so there is no pair to compare: the year rests on that one graha's condition, described above.")
        } else {
            lines += links.map(varsha.verdict)
        }
        let rows = links.isEmpty ? [] : [["The pair, with the role each holds", "How they stand", "Apart", "Result"]] + links.map {
            ["\(label($0.fast)) – \(label($0.slow))", $0.aspect == "None" ? "Not facing" : $0.aspect, $0.aspect == "None" ? "–" : String(format: "%.1f°", $0.gap),
             $0.yoga == nil ? "No link" : $0.yoga == "Easarapha" ? "Moving apart: no" : "Coming together: yes"]
        }
        return Block(head: "How the energies of the 3 grahas unfold this year", lines: lines, rows: rows, linesFirst: 2)
    }

    private var yearBlocks: [Block] {
        let lord = varsha.yearLord, power = varsha.strength(lord.code), munthesh = varsha.munthesh
        let moon = varsha.year.bhrigu
        return [
            Block(head: "The year as a whole", lines: varsha.synthesis(passages: passages)),
            Block(head: "\(Varsha.capital(Varsha.name(lord.code))), lord of the year", lines: [
                "The lord of the year, the Varshesha, sets the tone of the whole twelve months. This year it is \(Varsha.name(lord.code)), with a strength of \(String(format: "%.2f", power)) out of 20.",
                Varsha.yearThemes[lord.code] ?? ""] + varsha.yearLordWords(lord.code)),
            Block(head: "Muntha in the \(Chart.ordinal(varsha.munthaHouse)) house", lines: [
                "The Muntha is a moving point that starts at your birth lagna and advances one sign for every year of life. Where it lands shows where the year's attention gathers. This year it is in \(Names.rashi(varsha.munthaSign)), the \(Chart.ordinal(varsha.munthaHouse)) house of the annual chart.",
                Varsha.munthaHouses[varsha.munthaHouse - 1], varsha.munthaTemper]),
            Block(head: "Muntha in \(["Su", "Mo"].contains(munthesh) ? "the sign of the \(name(munthesh))" : "a sign of \(name(munthesh))")", lines: [Varsha.munthaLords[munthesh] ?? ""]),
            Block(head: "The Muntha's lord, \(munthesh == "Mo" || munthesh == "Su" ? "the " : "")\(name(munthesh))", lines: varsha.muntheshWords()),
            yogaBlock,
            Block(head: "The year's Bhrigu point", lines: [
                "The Bhrigu point, midway from Rahu to the Moon, marks a sensitive degree where events tend to ripen. In the annual chart it stands at \(Names.dms(moon.deg)) \(Names.rashi(moon.sign)), the \(Chart.ordinal(varsha.house(ofSign: moon.sign))) house of the year: \(Varsha.topics[varsha.house(ofSign: moon.sign) - 1]). Notice when the Moon or a slower graha crosses that degree during the year."]),
        ]
    }

    private var dashaBlocks: [Block] {
        var told: Set<Varsha.Strain> = [], houses: [Int: String] = [:]
        return varsha.mudda.map { period in
            Block(head: "\(name(period.lord)): \(day(period.start)) to \(day(period.end))", lines: varsha.period(period.lord, told: &told, houses: &houses), bullets: true)
        }
    }

    private var transitBlocks: [Block] {
        guard let moon = varsha.natal.graha("Mo") else { return [] }
        let begin = varsha.year.jd, close = begin + Varsha.length
        var seen: Set<String> = [], places: Set<String> = []
        return stays.enumerated().map { turn, stay in
            let house = (stay.sign - moon.sign + 12) % 12 + 1
            let until = stay.end >= close ? "the end of the year" : day(stay.end)
            let first = seen.insert(stay.code).inserted
            return Block(head: "\(name(stay.code)) in \(Names.rashi(stay.sign)), the \(Chart.ordinal(house)) from the Moon: \(stay.start <= begin ? "from the start of the year" : day(stay.start)) to \(until)",
                         lines: Varsha.transit(stay.code, fromMoon: house, fromLagna: (stay.sign - varsha.natal.asc.sign + 12) % 12 + 1, sign: stay.sign, first: first, again: !places.insert("\(stay.code)\(stay.sign)").inserted, turn: turn), bullets: true)
        }
    }

    /// the same stays counted from the lagna: what each does in outer life
    private var lagnaBlocks: [Block] {
        guard let moon = varsha.natal.graha("Mo") else { return [] }
        let begin = varsha.year.jd, close = begin + Varsha.length
        var places: Set<String> = []
        return stays.enumerated().map { turn, stay in
            let house = (stay.sign - varsha.natal.asc.sign + 12) % 12 + 1
            let until = stay.end >= close ? "the end of the year" : day(stay.end)
            return Block(head: "\(name(stay.code)) in \(Names.rashi(stay.sign)), the \(Chart.ordinal(house)) house from the lagna: \(stay.start <= begin ? "from the start of the year" : day(stay.start)) to \(until)",
                         lines: Varsha.lagnaTransit(stay.code, house: house, fromMoon: (stay.sign - moon.sign + 12) % 12 + 1, sign: stay.sign, again: !places.insert("\(stay.code)\(stay.sign)").inserted, turn: turn), bullets: true)
        }
    }

    /// Saturn's major passages that touch this year, and only those
    private var shaniBlocks: [Block] {
        let begin = varsha.year.jd, close = begin + Varsha.length
        let all = Shani.passages(natal: varsha.natal, from: begin, to: close)
        let side = { (challenging: Bool) -> [String] in
            let mine = all.filter { $0.challenging == challenging }
            let within = mine.filter { $0.start < close }
            var lines = within.map { passage -> String in
                let phases = passage.phases.count > 1 || passage.key == "sade"
                    ? " " + passage.phases.map { "\($0.name.isEmpty ? "In" : $0.name + ", in") \(Names.rashi($0.sign)): \(Shani.span($0.start, $0.end))." }.joined(separator: " ") : ""
                return "\(passage.title), \(Shani.span(passage.start, passage.end)) (\(passage.start <= begin && passage.end >= close ? "the whole of this year" : passage.start <= begin ? "this year until \(self.day(passage.end))" : "this year from \(self.day(passage.start))")).\(phases) \(passage.words)\(Shani.note(passage).map { " " + $0 } ?? "")"
            }
            if within.isEmpty { lines.append(challenging ? "None of Saturn's testing passages, from the Moon, the lagna or its own cycle, falls in this year." : "Saturn is not in one of its three supportive places from your birth Moon this year.") }
            return lines
        }
        return [Block(head: "Challenging Placements and Timing", lines: side(true), bullets: true),
                Block(head: "Supportive Placements and Timing", lines: side(false), bullets: true),
                Block(head: "How these are counted", lines: [Shani.method])]
    }

    /// Jupiter's places from the birth Moon over this year, each sign it holds read once with all its dates
    private var guruBlocks: [Block] {
        guard let moon = varsha.natal.graha("Mo") else { return [] }
        let mine = stays.filter { $0.code == "Ju" }
        var signs: [Int] = []
        for stay in mine where !signs.contains(stay.sign) { signs.append(stay.sign) }
        let when = { (sign: Int) in mine.filter { $0.sign == sign }.map { self.dates($0.start, $0.end) }.joined(separator: " and ") }
        var good: [String] = [], hard: [String] = []
        for sign in signs {
            let house = (sign - moon.sign + 12) % 12 + 1, helps = Guru.helps(house: house, sign: sign)
            let lagna = Varsha.lagnaWords("Ju", house: (sign - varsha.natal.asc.sign + 12) % 12 + 1, fromMoon: house == 1 ? 0 : helps ? 1 : -1)
            let line = "\(Guru.title(house: house)), in \(Names.rashi(sign)): \(when(sign)). \(Guru.words[house] ?? "")\(Guru.note(sign: sign, supportive: helps).map { " " + $0 } ?? "") \(lagna)"
            if helps { good.append(line) } else { hard.append(line) }
            if sign == varsha.natal.graha("Ju")?.sign, varsha.age >= 10 { good.append("Jupiter return, in \(Names.rashi(sign)): \(when(sign)). \(Guru.returning)") }
        }
        if good.isEmpty { good = ["Jupiter is not in one of its five supportive places from your birth Moon this year."] }
        if hard.isEmpty { hard = ["Jupiter holds none of its testing places from your birth Moon this year."] }
        return [Block(head: "Supportive Placements and Timing", lines: good, bullets: true),
                Block(head: "Challenging Placements and Timing", lines: hard, bullets: true),
                Block(head: "How these are counted", lines: [Guru.method])]
    }

    private var closingBlocks: [Block] {
        [Block(head: "How to use this report", lines: [
            "An annual chart never replaces the birth chart. It shows which parts of the birth chart are switched on this year. Read it together with the birth chart and the dasha that is running.",
            "The readings here describe conditions, in everyday language, and leave the choices with you. A graha is read as afflicted when it is debilitated, combust, at a gandanta degree (the last degree of a water sign or the first of a fire sign) or under 8 of 20 in Pancha-vargiya Bala; its good results are then given as conditional. Where a period asks for care, it names where attention is best spent; it does not predict misfortune.",
            "The method is Tajika, as taught in the Tajika Neelakanthi: the true solar return, the Muntha, Harsha and Pancha-vargiya Bala, the five office-bearers, the Ithasala and Easarapha yogas (whether two grahas are closing or parting) and the Mudda dasha. Positions come from the JPL DE440 ephemeris."])]
    }

    var pages: [AnyView] {
        var makers: [(Int) -> AnyView] = [{ _ in self.cover }, particulars, { self.natal.birthChart($0) }, { self.yearReport.birthChart($0) }, strengthPage]
        makers += textPages(header: "The Year Read", title: "The Year at a Glance", intro: dashaNote.isEmpty ? nil : dashaNote, blocks: yearBlocks)
        makers += textPages(header: "Mudda Dasha", title: "The Year in Periods: Mudda Dasha",
                            intro: "The Mudda dasha divides the year among the nine grahas, in the order and proportions of the lifelong Vimshottari dasha. Each period is read by the house its graha occupies in the annual chart, and then by that graha's condition there: a favourable house gives freely only when its graha is in a state to deliver.", blocks: dashaBlocks)
        let beforeTransits = makers.count
        makers += textPages(header: "Transits", title: "Slow Transits from the Lagna",
                            intro: "Jupiter, Saturn, Rahu and Ketu move slowly enough to colour months at a time. Here each is counted first from the lagna, the rising sign at birth, the count Light on Life prefers. It shows what a transit does in outer life: the events, circumstances and areas of life it touches. The count from Chandra follows; where the two agree, the reading is firm, and where they differ, read the passage as mixed.", blocks: lagnaBlocks)
        makers += textPages(header: "Transits", title: "Slow Transits from Chandra (Moon)",
                            intro: "Jupiter, Saturn, Rahu and Ketu move slowly enough to colour months at a time. Here each is counted from the Moon's sign at birth, the traditional gochara count, read after the lagna count, which shows how a passage is felt: in the mind, the mood and the inner life. Each is also read by how it stands in the sign it is passing: exalted, in its own sign, a friend's or an enemy's, or debilitated.", blocks: transitBlocks + closingBlocks)
        let transitPageCount = makers.count - beforeTransits
        makers.insert(contentsOf: textPages(header: "Saturn", title: "Saturn's Major Passages", intro: "Saturn's long passages set the background of several years at a time. These are the ones that fall within this year, counted from the Moon's sign at birth.", blocks: shaniBlocks)
            + textPages(header: "Jupiter", title: "Jupiter's Major Passages", intro: "Jupiter is the graha of growth, good counsel and good fortune, and it changes sign about once a year. These are its places within this year, counted from the Moon's sign at birth.", blocks: guruBlocks), at: makers.count - transitPageCount)
        return makers.enumerated().map { $1($0 + 1) }
    }

    /// Write the report as a vector PDF, one US Letter page per view.
    func write(to url: URL) -> Bool {
        var box = CGRect(x: 0, y: 0, width: 612, height: 792)
        guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { return false }
        for page in pages {
            ImageRenderer(content: page).render { _, draw in
                pdf.beginPDFPage(nil)
                draw(pdf)
                pdf.endPDFPage()
            }
        }
        pdf.closePDF()
        return true
    }

    /// Everything the report needs, read from the engine: the return for a year of life and the year's transits.
    static func make(engine: Engine, birth: Birth, natal: Chart, age: Int, node: String, ayanamsa: String) throws -> VarshaReport {
        let varsha = try Varsha.find(engine: engine, birth: birth, natal: natal, age: age, node: node, ayanamsa: ayanamsa)
        let transits = (try? engine.transits(from: varsha.year.jd, days: Varsha.length, node: node, ayanamsa: ayanamsa, natal: natal)) ?? []
        return VarshaReport(birth: birth, varsha: varsha, transits: transits)
    }
}
