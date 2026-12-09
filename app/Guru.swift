import Foundation

/// Jupiter's passages from the birth Moon, read the way Saturn's are (Shani): the five places where it gives
/// its good, and the seven where that good is harder to reach. Jupiter crosses a sign in about a year, so
/// one or two of these fall in every year, which makes them a natural part of the Varshaphala.
enum Guru {
    static let supportive: Set<Int> = [2, 5, 7, 9, 11]

    static func title(house: Int) -> String {
        house == 1 ? "Janma Guru, Jupiter over the Moon" : house == 8 ? "Ashtama Guru, Jupiter in the 8th from the Moon" : "Jupiter in the \(Chart.ordinal(house)) from the Moon"
    }

    /// what each place from the Moon brings, by house
    static let words: [Int: String] = [
        1: "Jupiter crosses the sign of your birth Moon. It lifts the spirits, but by tradition it unsettles your position: changes of place or role, more expense, and a habit of taking on too much. Keep plans modest and look after your health.",
        2: "One of Jupiter's five good places. Money comes more easily, family life warms and your words carry weight. A good time to save, to add to the household and to speak up.",
        3: "Efforts meet obstacles and bring less than expected, and there can be friction with siblings or colleagues or a change of position. Persist without forcing.",
        4: "Home and peace of mind need attention: relatives, property or a move can bring worry. Keep the home simple and stay out of family quarrels.",
        5: "One of Jupiter's five good places. Thinking is clear and advice is good, and children, learning and creative work prosper. A good time to study, to teach and to begin what you believe in.",
        6: "Health, debts and opponents ask for care, daily work feels heavier and help is thinner than usual. Good habits and paying what is owed are the remedy.",
        7: "Jupiter stands directly opposite your Moon and looks straight at it, one of its five good places. Partnership, marriage and agreements are favoured, travel goes well and other people bring opportunity.",
        8: "Jupiter's hardest place. Good fortune feels withdrawn, tiredness and delays are common and sound guidance is hard to find. Avoid risk with money and health; study and inner work do well.",
        9: "Jupiter's happiest place. Fortune, teachers, long journeys and faith open up, and efforts meet with luck. A good time for higher study, for pilgrimage and for seeking guidance.",
        10: "Work and standing are under some strain: a change of role, pressure from those above you or effort that goes unrecognised. Keep your conduct clean and your decisions unhurried.",
        11: "The best place Jupiter can hold. Income and gains rise, wishes are met, and friends and elders help. A good time to ask, to join with others and to collect what is due.",
        12: "Expenses rise, and travel or distance from home is likely. Money is well spent on learning, good causes and spiritual things; guard against waste.",
    ]
    static let returning = "Jupiter comes back to the sign it held when you were born, about every twelve years. A new cycle of growth begins: a good year to set your aims for the next twelve."

    /// what Jupiter's own dignity in the sign adds
    static func note(sign: Int, supportive: Bool) -> String? {
        switch sign {
        case 3: return "Jupiter is exalted in Karka (Cancer), " + (supportive ? "so the support is full." : "which softens the strain.")
        case 9: return "Jupiter is debilitated in Makara (Capricorn), " + (supportive ? "so the support comes after more effort." : "so the strain is felt more.")
        case 8, 11: return "Jupiter is in its own sign, \(Names.rashi(sign)), " + (supportive ? "so the support is dependable." : "which softens the strain.")
        default: return nil
        }
    }

    static let method = "Counted from the sign of the Moon at birth. Jupiter takes about a year to cross a sign and twelve to circle the zodiac, so one or two of its places fall in every year. It gives its good in the 2nd, 5th, 7th, 9th and 11th from the Moon; in the other places that good is harder to reach, and the 8th is the hardest. Jupiter's testing places are milder than Saturn's: help is thinner, but no weight is added. Every passage acts within what the running dasha allows."
}
