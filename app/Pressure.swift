/// A malefic's pull on a house or a graha, read in three steps: the influence (Light on Life: a natural malefic in or
/// aspecting a house brings out its harder side and holds back its easier side), how it is likely to be lived, and
/// the constructive way to work with it.
extension Lore {
    /// for each malefic: how its pressure tends to be lived, and the same energy used well
    static let pressure: [String: (lived: String, gift: String)] = [
        "Su": ("pressure from authority, pride or other people's expectations", "personal sovereignty: self-respect and leadership without dominance"),
        "Ma": ("friction, haste or restlessness", "initiative, courage and the resourcefulness to act"),
        "Sa": ("delay, duty, restriction or a sense of burden", "structure, patience and healthy limits that make things last"),
        "Ra": ("unrest, craving or unconventional turns that are hard to settle", "fresh ideas, wider horizons and discernment about what is truly wanted"),
        "Ke": ("detachment, loss of interest or a sense that something is missing", "inner depth, the ability to let go, and insight"),
        "Mo": ("changing moods and emotional ebb", "sensitivity, reflection and emotional honesty"),
        "Me": ("worry, scattered thinking or mixed messages", "clear thought and careful communication"),
    ]

    /// papa-kartari on each house: how being hemmed in between malefics tends to be lived, and how to work with it
    static let hemmedHouse: [(lived: String, gift: String)] = [
        ("pressure on health, confidence and self-direction, with less natural protection", "care of the body, self-trust and clear personal boundaries"),
        ("strain on money, family harmony or speech", "careful budgeting, measured speech and steady saving"),
        ("obstacles to effort and friction with siblings or peers", "disciplined practice and focused courage"),
        ("pressure on inner peace, home life and the bond with the mother, with competing family demands", "emotional and family boundaries, authority over one's own living space, and a stable private life"),
        ("pressure on creativity, study, children or the ease of simple joy", "patient study, steady creative practice and nurturing without anxiety"),
        ("pressure through health routines, workload or conflict", "healthy routines, willing service and a firm, fair way with conflict"),
        ("strain in partnership, with the needs of self and other pulling apart", "clear agreements, mutual respect and honest dialogue"),
        ("pressure around shared resources, sudden change or hidden matters", "resilience, care with joint finances and inner work"),
        ("pressure on faith, teachers, the father or good fortune", "a personal, tested philosophy, and respect earned rather than assumed"),
        ("the weight of responsibility and competing demands in work and reputation", "sound structure, integrity and well-paced ambition"),
        ("gains that come unevenly and friction within networks", "patience with long-held aims and choosing allies well"),
        ("pressure around expenses, sleep and the need for retreat", "restful routines, mindful spending and spiritual practice"),
    ]

    /// one sentence: how a malefic's pressure on these matters is likely to be lived, and how to work with it
    static func working(_ code: String, on matters: String) -> String? {
        guard let p = pressure[code] else { return nil }
        var parts = matters.components(separatedBy: ", ")
        if parts.count > 1 { let last = parts.removeLast(); parts[parts.count - 1] += " and " + last }
        return "can bring \(p.lived) to its matters (\(parts.joined(separator: ", "))); worked with, the same energy gives \(p.gift)."
    }
}

extension Chart {
    /// a malefic named for what makes it one: Mercury and the Moon are malefic only by condition
    func maleficName(_ code: String) -> String {
        switch code {
        case "Me": return "Mercury, made malefic by \(mercuryMalefics.map { Names.lords[$0] ?? $0 }.joined(separator: " and "))"
        case "Mo": return "The waning Moon"
        case "Su": return "The Sun, a natural malefic"
        default: return "\(Names.lords[code] ?? code), a natural malefic"
        }
    }
}
