import SwiftUI

/// The atmakaraka (the soul's significator) and the amatyakaraka (its minister, the work through which it
/// is served): which graha takes each role in this chart, the qualities it brings, and the purpose it sets.
struct AtmaAmatyaCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    /// as atmakaraka: the qualities the graha gives the soul, and the lesson or purpose it sets
    static let atma: [String: (qualities: String, purpose: String)] = [
        "Su": ("Dignity, self-respect, a natural sense of authority and a wish to shine.", "To lead and stand in one's own light without pride: learning humility, and using power for others' good."),
        "Mo": ("Sensitivity, warmth, care for others and a strong emotional life.", "To grow emotionally steady: caring for others without losing oneself, and finding peace of mind."),
        "Ma": ("Courage, drive, energy and the will to act and protect.", "To master anger and impatience, and to use strength and courage in the service of what is right."),
        "Me": ("Intelligence, curiosity, wit and skill with words and ideas.", "To use the mind honestly: speaking truth, learning continually, and not letting cleverness outrun integrity."),
        "Ju": ("Wisdom, faith, generosity and a wish to teach and guide.", "To grow in wisdom and goodness, honour teachers, and guide others without becoming self-righteous."),
        "Ve": ("Love, charm, a sense of beauty and enjoyment of life.", "To learn pure love: balancing desire and pleasure with devotion, and finding beauty that does not bind."),
        "Sa": ("Endurance, discipline, seriousness and a deep sense of duty.", "To learn patience and acceptance: serving others, carrying responsibility, and meeting hardship without bitterness."),
    ]
    /// as amatyakaraka: the kind of work and support through which the soul's purpose is carried out
    static let amatya: [String: (qualities: String, purpose: String)] = [
        "Su": ("Leadership, confidence, visibility, and support from people in authority.", "Work that leads or governs: management, public service, running one's own enterprise, any role at the head of things."),
        "Mo": ("Empathy, adaptability, a feel for people and for the public.", "Work that cares for or serves the public: health, hospitality, counselling, food, homes, anything that nurtures."),
        "Ma": ("Energy, decisiveness, technical and physical skill, and competitive spirit.", "Work that acts and builds: engineering, property, sport, surgery, the armed or emergency services, hands-on trades."),
        "Me": ("Communication, analysis, adaptability and a quick commercial sense.", "Work with information: writing, media, teaching skills, business and trade, accounting, technology and data."),
        "Ju": ("Knowledge, good judgement, ethics and the trust of others.", "Work that advises and teaches: education, law, finance, consulting, mentoring, spiritual or religious guidance."),
        "Ve": ("Taste, diplomacy, creativity and an ease with people.", "Work with beauty and relationships: the arts, design, fashion, music, hospitality, luxury goods, negotiation."),
        "Sa": ("Persistence, organisation, reliability and the patience for long work.", "Work that serves the many over time: large organisations, structures and systems, research, labour, social causes."),
    ]

    private func name(_ code: String) -> String { Names.lords[code] ?? code }

    @ViewBuilder private func role(_ title: String, _ short: String, _ about: String, _ code: String, _ table: [String: (qualities: String, purpose: String)], purposeTitle: String) -> some View {
        let g = chart.graha(code)
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(title).font(Ink.serif(17)).foregroundStyle(Ink.gold)
                Text(short).font(.caption).foregroundStyle(.secondary)
            }
            Text(about).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(name(code)).font(.headline).foregroundStyle(Tint.graha(code)).onTapGesture { store.pick = .graha(code) }
                if let g { Text("\(Names.dms(g.deg)) in \(Names.rashi(g.sign)), the \(Chart.ordinal(chart.house(ofSign: g.sign))) house").foregroundStyle(.secondary) }
            }
            if let words = table[code] {
                (Text("Qualities  ").fontWeight(.semibold) + Text(words.qualities)).fixedSize(horizontal: false, vertical: true)
                (Text(purposeTitle + "  ").fontWeight(.semibold) + Text(words.purpose)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(Tint.graha(code).opacity(0.07)))
    }

    var body: some View {
        let k = chart.jaimini.karakas
        VStack(alignment: .leading, spacing: 10) {
            if k.count >= 2 {
                role("Atmakaraka", "the soul's significator", "The graha furthest through its sign. It shows what the soul most wants to learn in this life: its central qualities and its lesson.", k[0], Self.atma, purposeTitle: "Purpose")
                role("Amatyakaraka", "the soul's minister", "The graha next furthest through its sign. It serves the atmakaraka, showing the work, career and support through which that purpose is carried out.", k[1], Self.amatya, purposeTitle: "Purpose in work")
                Text("Together: the atmakaraka is what the soul is here to learn; the amatyakaraka is how it gets on with it in the world.")
                    .font(.callout).italic().foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("The karakas could not be found for this chart.").foregroundStyle(.secondary)
            }
        }
    }
}
