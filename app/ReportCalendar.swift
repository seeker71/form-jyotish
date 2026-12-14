import SwiftUI

/// The birth star, its pada, the yoga and the karana read in full, after the Hindu Calendar page.
extension Report {
    private func head(_ words: String) -> some View { Text(words).font(Ink.times(12)).bold().foregroundColor(Ink.gold) }
    private func sub(_ words: String) -> some View { Text(words).font(Ink.times(10.8)).italic().foregroundColor(Ink.gold) }

    /// what the Moon's pada adds: the navamsha sign it falls in, that sign's lord, and vargottama when the two signs agree
    func padaWords(_ moon: Graha) -> String {
        let sign = moon.navamsa, lord = Chart.signLords[sign], name = Names.lords[lord] ?? lord
        let start = Double(moon.nak) * 40.0 / 3 + Double(moon.pada - 1) * 10.0 / 3
        let span = { (lon: Double) -> String in let d = lon.truncatingRemainder(dividingBy: 30); return "\(Int(d))°\(String(format: "%02d", Int((d - Double(Int(d))) * 60 + 0.5)))′" }
        var words = "Each nakshatra spans 13°20′ and is divided into four quarters, or padas, of 3°20′ each. The Moon stood in the \(Chart.ordinal(moon.pada)) pada of \(moon.nak_name), from \(span(start)) to \(span(start + 10.0 / 3)) of \(Names.rashi(Int(start / 30)))."
        words += " Every pada falls in one sign of the navamsha, the chart of the ninth divisions, which Light on Life reads as the fruit of the birth chart: what a placement grows into over a life. This pada falls in the navamsha of \(Names.rashi(sign)), ruled by \(name). \(Lore.sign(sign))"
        words += " So the nakshatra gives the mind its basic character, and the pada gives the particular way that character comes out: here it is coloured by \(Names.rashi(sign)) and by the condition of \(name), its lord, in the chart."
        if sign == moon.sign { words += " The Moon's navamsha sign is the same as its birth sign, which makes it vargottama: what the Moon promises in the birth chart is confirmed in its fruit, and the mind is steadier and more true to itself." }
        else { words += " The Moon's sign, \(Names.rashi(moon.sign)), describes the feelings themselves; the navamsha sign, \(Names.rashi(sign)), describes how they mature and what they ripen into as life goes on." }
        return words
    }

    /// The birth star, pada, yoga and karana, each read in full, on as many pages as they need.
    var calendarPages: [(Int) -> AnyView] {
        var pieces: [Piece] = []
        if let moon = chart.graha("Mo") {
            let kind = Lore.nakClasses.first { $0.members.contains(moon.nak) }
            var opening = "A nakshatra is one of the 27 star-groups the Moon passes through in a month, about one a day. The one the Moon held at birth is the birth star, the janma nakshatra. The Moon is the manas, the mind: feeling, memory, the moods that come and go, and what brings comfort and rest. Its nakshatra is therefore the most personal mark in the chart; it describes the inner weather a person lives in every day, and it sets the Vimshottari dasha, which begins from the lord of this nakshatra, \(Names.lords[moon.nak_lord] ?? moon.nak_lord)."
            if let kind { opening += " \(moon.nak_name) is a \(kind.name) nakshatra, and the Moon there inclines \(kind.inclines)." }
            pieces.append(Piece(gap: 11, view: AnyView(VStack(alignment: .leading, spacing: 4) {
                head("The birth star: \(moon.nak_name), pada \(moon.pada)"); prose(opening)
            })))
            pieces.append(Piece(gap: 9, view: AnyView(VStack(alignment: .leading, spacing: 2) {
                sub("\(moon.nak_name) and the mind"); prose(Lore.birthStar[moon.nak])
            })))
            pieces.append(Piece(gap: 9, view: AnyView(VStack(alignment: .leading, spacing: 2) {
                sub("The pada: the \(Chart.ordinal(moon.pada)) quarter"); prose(padaWords(moon))
            })))
        }
        let yoga = chart.day.yoga
        pieces.append(Piece(gap: 17, view: AnyView(VStack(alignment: .leading, spacing: 4) {
            head("The yoga: \(Names.yogas[yoga])")
            prose("The yoga is found by adding the positions of the Sun and the Moon and dividing the circle into 27 parts, so it tells how the soul's will and the mind's feelings work together in a person.")
            prose(Lore.yogaInFull[yoga])
        })))
        let karana = Names.karana(chart.day.karana)
        pieces.append(Piece(gap: 17, view: AnyView(VStack(alignment: .leading, spacing: 4) {
            head("The karana: \(karana)")
            prose(Lore.karanaInFull[karana] ?? "")
        })))
        pieces.append(Piece(gap: 17, view: AnyView(Text(Lore.balance).font(Ink.times(10)).italic().fixedSize(horizontal: false, vertical: true))))
        return flow(header: "Hindu Calendar", title: "Understanding the Hindu Calendar, continued", pieces: pieces, top: 108)
    }
}
