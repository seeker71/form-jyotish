import Foundation

/// The Ishta Devata, the form of the divine a person is drawn to, as Jaimini reads it: from the sign twelfth
/// from the karakamsa in the navamsa (the atmakaraka's navamsa sign), by the grahas that stand there, or by
/// that sign's lord when it is empty. The deities follow Jaimini's Upadesha Sutras (1.2.72 to 79); the forms of
/// Vishnu beside them follow Parashara's list of the grahas' avataras. Teachers differ on the details, so the
/// report says which rule it used.
extension Lore {
    struct Devata {
        let name: String
        /// the form of Vishnu Parashara gives the same graha
        let avatara: String
        let qualities: String
        let mantra: String
        let day: String
        let honour: String
    }

    static let ishtaDevata: [String: Devata] = [
        "Su": Devata(name: "Shiva", avatara: "Rama",
                     qualities: "stillness and truthfulness; the one who dissolves what is finished so that what is real remains; austerity joined to compassion",
                     mantra: "Om Namah Shivaya", day: "Monday",
                     honour: "water or milk poured over a linga, bilva leaves, and time kept for silence and meditation"),
        "Mo": Devata(name: "Gauri (Parvati)", avatara: "Krishna",
                     qualities: "the mother's nourishing power; devotion that does not waver; gentleness that carries great strength",
                     mantra: "Om Gauryai Namah", day: "Monday",
                     honour: "white flowers, a lamp lit at dusk, the care of mothers and the feeding of others"),
        "Ma": Devata(name: "Skanda (Kartikeya, Subrahmanya)", avatara: "Narasimha",
                     qualities: "courage and discipline; the commander who protects and who cuts through ignorance with one clear aim",
                     mantra: "Om Sharavanabhavaya Namah", day: "Tuesday",
                     honour: "red flowers, a steady daily discipline, and standing up for those who cannot protect themselves"),
        "Me": Devata(name: "Vishnu", avatara: "Buddha",
                     qualities: "the one who preserves and keeps the world in order; discernment, balance, and a compassion that sustains",
                     mantra: "Om Namo Narayanaya", day: "Wednesday",
                     honour: "tulsi leaves, the study and recitation of sacred texts (the Vishnu Sahasranama above all), and truthful speech"),
        "Ju": Devata(name: "Sambashiva (Shiva with Shakti)", avatara: "Vamana",
                     qualities: "the teacher's grace: wisdom joined to compassion, the auspicious one who gives knowledge and blessing together",
                     mantra: "Om Namah Shivaya", day: "Thursday",
                     honour: "yellow flowers, respect and service given to one's teachers, and time given to study and to teaching"),
        "Ve": Devata(name: "Lakshmi", avatara: "Parashurama",
                     qualities: "abundance, beauty and harmony; generosity, and the good fortune that follows what is kept clean and offered freely",
                     mantra: "Om Shrim Mahalakshmyai Namah", day: "Friday",
                     honour: "a lamp and fresh flowers (the lotus is hers), a clean and ordered home, and giving to others from what one has"),
        "Sa": Devata(name: "Vishnu (Narayana)", avatara: "Kurma",
                     qualities: "endurance and duty; the one who upholds the world patiently and is reached through service",
                     mantra: "Om Namo Narayanaya", day: "Saturday",
                     honour: "a sesame-oil lamp, service to elders, to workers and to those in need, and patience kept in one's own duties"),
        "Ra": Devata(name: "Durga", avatara: "Varaha",
                     qualities: "the invincible mother who protects; fearlessness before what overwhelms, and the power that clears illusion",
                     mantra: "Om Dum Durgayai Namah", day: "Tuesday or Friday",
                     honour: "red flowers, the nine nights of Navaratri, and the recitation of her praises (the Durga Saptashati)"),
        "Ke": Devata(name: "Ganesha", avatara: "Matsya",
                     qualities: "the remover of obstacles and lord of beginnings; wisdom, discrimination, and release from what binds",
                     mantra: "Om Gam Ganapataye Namah", day: "Tuesday, and the fourth day of each lunar fortnight (Chaturthi)",
                     honour: "durva grass and sweets (modaka), and remembering him first at the start of any undertaking"),
    ]
}

extension Chart {
    /// The sign twelfth from the karakamsa in the navamsa, the graha that names the Ishta Devata, whether the reading
    /// had to go to that sign's lord because the sign is empty, and the others that stand there too. Where more than
    /// one graha stands there, the strongest names the deity: dignity in the navamsa first, then the graha's
    /// condition in the birth chart, then a kendra or kona from the lagna.
    var ishta: (sign: Int, grahas: [String], byLord: Bool, also: [String], why: String) {
        let sign = (jaimini.karakamsa + 11) % 12
        let there = grahas.filter { $0.navamsa == sign && Lore.ishtaDevata[$0.id] != nil }.map(\.id)
        guard !there.isEmpty else { return (sign, [Chart.signLords[sign]], true, [], "") }
        let ranked = there.sorted { ishtaStrength($0).score > ishtaStrength($1).score }
        let first = ranked[0], why = ishtaStrength(first).words
        return (sign, [first], false, Array(ranked.dropFirst()), ranked.count > 1 ? "\(Names.lords[first] ?? first) is the strongest of them\(why.isEmpty ? "" : " (\(why))"), so it names the deity" : "")
    }

    /// how strong a graha is for naming the Ishta Devata, with the reasons in words
    func ishtaStrength(_ code: String) -> (score: Int, words: String) {
        guard let g = graha(code) else { return (0, "") }
        var score = 0, words: [String] = []
        if Lore.exalted[code] == g.navamsa { score += 6; words.append("exalted in the navamsa") }
        else if Chart.signLords[g.navamsa] == code { score += 4; words.append("in its own sign in the navamsa") }
        else if let e = Lore.exalted[code], (e + 6) % 12 == g.navamsa { score -= 6; words.append("debilitated in the navamsa") }
        let birth = condition(code)
        score += birth.rank
        if ["Exalt.", "Own", "Debil."].contains(g.status) || g.combust == true { words.append(birth.words + " at birth") }
        let h = house(ofSign: g.sign)
        if [1, 4, 7, 10, 5, 9].contains(h) { score += 1; words.append("in the \(Chart.ordinal(h)) house") }
        return (score, words.joined(separator: ", "))
    }
}
