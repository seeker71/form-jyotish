import SwiftUI

/// The Ishta Devata on the Reading page: who it is for this chart, how it was found, the qualities it holds,
/// and how to work with it, first as the tradition does and then in a way that fits a modern life.
struct IshtaDevataCard: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    /// a modern way of devotion to the deity each graha points to: simple, daily, and possible in any life
    static let modern: [String: String] = [
        "Su": "Sit in silence for ten minutes each morning, ideally at sunrise. Keep your word, especially when it costs you. Let go each week of one thing that has run its course: a habit, a grudge, a commitment that no longer serves.",
        "Mo": "Light a candle at dusk and spend a few quiet minutes with whatever you feel, without fixing it. Cook for someone, call your mother or a mother figure, and care for your own rest as a practice, not a reward.",
        "Ma": "Keep one daily discipline you never skip: training, a run, a set practice. Speak up for someone who is being overlooked. When a decision is clear, act on it cleanly rather than circling it.",
        "Me": "Read a few lines of something that steadies you each day and journal one honest sentence about it. Practise truthful, kind speech: no gossip for a week, then a month. Keep order in your space and your accounts.",
        "Ju": "Find a teacher, course or tradition to learn from and show up regularly. Share what you know freely: mentor someone, answer a question patiently. Keep a gratitude list and give to a cause that educates.",
        "Ve": "Keep your home clean, beautiful and welcoming, with fresh flowers if you can. Give generously from what you have, including time and attention. Make or enjoy art as an offering rather than a distraction.",
        "Sa": "Volunteer regularly, especially with the elderly, the sick or people doing hard work. Do one patient, unglamorous task well each day. Simplify: own less, keep commitments, and meet delays without complaint.",
        "Ra": "When fear or overwhelm rises, name it, breathe slowly and repeat her mantra a few times. Keep a short protective practice for transitions: a new job, a move, a hard conversation. Clear what is false: cut down on noise, scrolling and illusion.",
        "Ke": "Begin each new project, day or journey by pausing to ask for clear passage, with his mantra or a quiet intention. Notice obstacles as teachers rather than enemies. Practise letting go: declutter, detach from outcomes, and meditate.",
    ]

    private func name(_ code: String) -> String { Names.lords[code] ?? code }

    var body: some View {
        let found = chart.ishta, ak = chart.jaimini.karakas.first ?? ""
        VStack(alignment: .leading, spacing: 10) {
            Text("The Ishta Devata is the form of the divine a person is most naturally drawn to: the one who guides the soul toward freedom. It is found from the atmakaraka: \(name(ak)) is the atmakaraka here, its navamsa sign (the karakamsa) is \(Names.rashi(chart.jaimini.karakamsa)), and the sign twelfth from it is \(Names.rashi(found.sign)). \(found.byLord ? "No graha stands there in the navamsa, so its lord \(name(found.grahas.first ?? "")) names the deity." : found.also.isEmpty ? "\(name(found.grahas[0])) stands there in the navamsa and names the deity." : "\(Varsha.list(([found.grahas[0]] + found.also).map(name))) stand there in the navamsa; \(found.why).")")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            ForEach(found.grahas, id: \.self) { code in
                if let d = Lore.ishtaDevata[code] {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(d.name).font(Ink.serif(19)).foregroundStyle(Ink.gold)
                            Text("through \(name(code))").font(.callout).foregroundStyle(Tint.graha(code)).onTapGesture { store.pick = .graha(code) }
                        }
                        (Text("Who  ").fontWeight(.semibold) + Text("\(d.name); in the line that gives a form of Vishnu for every graha, \(d.avatara)."))
                            .fixedSize(horizontal: false, vertical: true)
                        (Text("Qualities  ").fontWeight(.semibold) + Text(d.qualities.prefix(1).uppercased() + d.qualities.dropFirst() + "."))
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Working with them, as the tradition does").font(.subheadline).fontWeight(.semibold).foregroundStyle(Ink.gold).padding(.top, 4)
                        (Text("Mantra  ").fontWeight(.semibold) + Text(d.mantra).italic()).fixedSize(horizontal: false, vertical: true)
                        (Text("Day  ").fontWeight(.semibold) + Text(d.day)).fixedSize(horizontal: false, vertical: true)
                        (Text("Offering  ").fontWeight(.semibold) + Text(d.honour.prefix(1).uppercased() + d.honour.dropFirst() + ".")).fixedSize(horizontal: false, vertical: true)
                        if let now = Self.modern[code] {
                            Text("Working with them in a modern life").font(.subheadline).fontWeight(.semibold).foregroundStyle(Ink.gold).padding(.top, 4)
                            Text(now).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Tint.graha(code).opacity(0.07)))
                }
            }
            Text("Devotion works best when it is simple and regular: a few minutes each day given wholeheartedly does more than a long practice kept now and then.")
                .font(.callout).italic().foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
