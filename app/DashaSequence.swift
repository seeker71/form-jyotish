import SwiftUI

/// The Vimshottari periods as one dated sequence, laid out the way Shri Jyoti Star shows them: a row for each
/// period at the deepest level chosen, with its start date, the age then, and the lord of every level in the
/// graha's colour. A row is bold where a new period begins one level up. The list runs down in columns, from
/// the moment chosen: now, the birth, or any row clicked.
struct DashaSequence: View {
    @EnvironmentObject var store: Store
    let chart: Chart

    /// how many levels each row names: 2 antardasha, 3 pratyantardasha, 4 sookshma, 5 prana
    @AppStorage("sequenceLevels") private var levels = 3
    /// the moment the list begins at; nil begins at now
    @State private var anchor: Double?

    private static let perColumn = 26, columns = 3
    private static var count: Int { perColumn * columns }

    struct Row: Identifiable {
        var lords: [String]
        var start: Double
        var end: Double
        /// the first period of its parent: a new period begins one level up here
        var opens: Bool
        var id: Double { start }
    }

    private var today: Double { Date().timeIntervalSince1970 / 86400 + 2440587.5 }

    /// `count` periods at the chosen depth, from the one running at `from` onward
    private func rows(from: Double) -> [Row] {
        var found: [Row] = []
        func walk(_ period: Period, _ path: [String], _ level: Int, _ first: Bool) {
            guard found.count < Self.count, period.end > from else { return }
            let lords = path + [period.lord]
            if level == levels { found.append(Row(lords: lords, start: period.start, end: period.end, opens: first && level > 1)); return }
            for (index, part) in Vimshottari.parts(of: period).enumerated() { walk(part, lords, level + 1, index == 0) }
        }
        for maha in chart.dasha where found.count < Self.count { walk(maha, [], 1, true) }
        return found
    }

    private func date(_ jd: Double) -> String {
        let format = DateFormatter(); format.dateFormat = "dd/MM/yyyy"; format.timeZone = store.zone
        return format.string(from: Names.date(julianDay: jd))
    }
    private func age(_ jd: Double) -> String { String(format: "%.1f", max(0, (jd - chart.jd) / 365.25)) }

    private func column(_ rows: ArraySlice<Row>, now: Double) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 0) {
                Text("Start date").frame(width: 92, alignment: .leading)
                Text("Age").frame(width: 40, alignment: .trailing).padding(.trailing, 10)
                Text("Dashas")
            }
            .font(.caption).foregroundStyle(.secondary).padding(.bottom, 3)
            ForEach(rows) { row in
                let running = row.start <= now && now < row.end
                HStack(spacing: 0) {
                    Text(date(row.start)).frame(width: 92, alignment: .leading)
                        .contentShape(Rectangle())
                        .onTapGesture { store.go(to: row.start + 0.001) }
                        .help("Show the charts at the start of this period")
                    Text(age(row.start)).frame(width: 40, alignment: .trailing).padding(.trailing, 10)
                    HStack(spacing: 6) {
                        ForEach(Array(row.lords.enumerated()), id: \.offset) { _, lord in
                            Text(lord).foregroundStyle(Tint.graha(lord)).frame(width: 22, alignment: .leading)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture { anchor = row.start + 0.001 }
                    .help("Move this period to the top")
                }
                .fontWeight(row.opens ? .bold : .regular)
                .padding(.horizontal, 4).padding(.vertical, 1)
                .background(RoundedRectangle(cornerRadius: 4).fill(Ink.navy.opacity(running ? 0.12 : 0)))
            }
        }
        .monospacedDigit()
        .frame(width: 92 + 50 + CGFloat(levels) * 28 + 16, alignment: .topLeading)
    }

    var body: some View {
        let now = store.viewDay ?? today
        let from = anchor ?? now
        let list = rows(from: from)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Button("Now") { anchor = nil }.buttonStyle(BrandButton(small: true))
                    .help("Put the periods running at the time bar's moment at the top")
                Button("Birth") { anchor = chart.jd }.buttonStyle(BrandButton(small: true))
                    .help("Put the periods running at birth at the top")
                Rectangle().fill(Ink.champagne).frame(width: 1, height: 18)
                Button { if let first = list.first, let last = list.last { anchor = max(chart.jd, from - (last.end - first.start)) } } label: { Image(systemName: "chevron.left") }
                    .buttonStyle(BrandButton(square: true, small: true)).help("Back one page")
                Text("Date").font(.callout)
                Button { if let last = list.last { anchor = last.end + 0.001 } } label: { Image(systemName: "chevron.right") }
                    .buttonStyle(BrandButton(square: true, small: true)).help("Forward one page")
                Rectangle().fill(Ink.champagne).frame(width: 1, height: 18)
                Button { levels = max(2, levels - 1) } label: { Image(systemName: "minus") }
                    .buttonStyle(BrandButton(square: true, small: true)).disabled(levels <= 2).help("Show fewer levels")
                Text("Levels \(levels)").font(.callout).monospacedDigit()
                Button { levels = min(5, levels + 1) } label: { Image(systemName: "plus") }
                    .buttonStyle(BrandButton(square: true, small: true)).disabled(levels >= 5).help("Show more levels")
                Spacer()
                Text(["", "", "Maha · Antar", "Maha · Antar · Pratyantar", "Maha · Antar · Pratyantar · Sookshma", "Maha · Antar · Pratyantar · Sookshma · Prana"][levels])
                    .font(.caption).foregroundStyle(.secondary)
            }
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 26) {
                    ForEach(0..<Self.columns, id: \.self) { index in
                        let slice = list.dropFirst(index * Self.perColumn).prefix(Self.perColumn)
                        if !slice.isEmpty {
                            column(slice, now: now)
                            if index < Self.columns - 1 { Rectangle().fill(Ink.champagne.opacity(0.6)).frame(width: 1) }
                        }
                    }
                }
            }
            Text("Bold rows open a new period one level up. The shaded row is running at the time bar's moment. Click a date to move the charts there; click the lords to bring that period to the top.")
                .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
