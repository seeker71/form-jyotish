import SwiftUI

/// The atmakaraka (the significator of soul) and the amatyakaraka (the significator of mind, as Light on Life
/// names it): which graha takes each role in this chart, the qualities it brings, and the purpose it sets.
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
    /// as amatyakaraka, the significator of mind (Light on Life): the kind of mind it gives, and what that mind is for
    static let amatya: [String: (qualities: String, purpose: String)] = [
        "Su": ("A clear, confident and purposeful mind that likes to lead its own thinking.", "To think independently and with integrity, and to give direction to others through a settled sense of what is right."),
        "Mo": ("A sensitive, receptive and imaginative mind, quick to feel what others feel.", "To understand through feeling and care, and to keep the mind's moods steady enough to serve."),
        "Ma": ("A sharp, decisive and energetic mind that goes straight to the point.", "To act on clear thought with courage, and to temper haste with patience."),
        "Me": ("A quick, analytical, curious and articulate mind.", "To learn, discriminate and communicate well, and to keep cleverness in the service of truth."),
        "Ju": ("A wise, broad and principled mind, drawn to meaning and understanding.", "To grow in understanding and good judgement, and to share it as counsel and teaching."),
        "Ve": ("A refined, harmonious and artistic mind that seeks balance and beauty.", "To bring grace and fairness into thought and relationship, without being swayed by pleasure."),
        "Sa": ("A serious, patient and thorough mind, able to concentrate for long periods.", "To think deeply and steadily, and to let discipline turn worry into wisdom."),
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
                role("Amatyakaraka", "the significator of mind", "The graha next furthest through its sign. Light on Life names it the significator of mind: the faculty through which the soul's purpose is understood and carried out.", k[1], Self.amatya, purposeTitle: "Purpose of the mind")
                Text("Together: the atmakaraka is what the soul is here to learn; the amatyakaraka is the mind that learns it.")
                    .font(.callout).italic().foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("The karakas could not be found for this chart.").foregroundStyle(.secondary)
            }
        }
    }
}
