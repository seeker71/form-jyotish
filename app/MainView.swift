import SwiftUI
import UniformTypeIdentifiers

/// The window: saved charts at the side, a workspace of cards, the inspector, and one time bar under them all.
struct MainView: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var updater: Updater

    var body: some View {
        NavigationSplitView {
            // the list above, the settings below it as a plain second row: nothing laid over the list
            // the clients on Warm Ivory, surname first and in order of surname; the chosen one a navy pill
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(store.births.sorted { Birth.listed($0.name).lowercased() < Birth.listed($1.name).lowercased() }) { birth in
                            let chosen = store.current == birth.id
                            Button { store.current = birth.id } label: {
                                Text(Birth.listed(birth.name)).font(Ink.serif(15, chosen ? .semibold : .regular)).lineLimit(1)
                                    .foregroundStyle(chosen ? Ink.ivory : Ink.navy)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Capsule().fill(Ink.navy.opacity(chosen ? 1 : 0)))
                                    .contentShape(Capsule())
                            }
                            .buttonStyle(.plain)
                            .contextMenu { Button("Delete", role: .destructive) { store.remove(birth.id) } }
                        }
                    }
                    .padding(.horizontal, 10).padding(.vertical, 8)
                }
                Rectangle().fill(Ink.champagne.opacity(0.6)).frame(height: 1)
                ChartSettings().padding(.top, 8)
            }
            .fontDesign(.serif).foregroundStyle(Ink.navy).tint(Ink.navy)
            // the ivory and the parchment stop at the top bar, so the navy band shows through it
            .background(Ink.ivory, ignoresSafeAreaEdges: [])
            .navigationSplitViewColumnWidth(min: 170, ideal: 190)
            .toolbar { Button { store.add() } label: { Label("New chart", systemImage: "plus") } }
        } detail: {
            // the tabs stand above the zoomed area, not in it: see WorkspaceTabs
            VStack(spacing: 0) {
                // the tabs wear the page's own ground: parchment
                WorkspaceTabs().background(Ink.parchment, ignoresSafeAreaEdges: [])
                Rectangle().fill(Ink.champagne.opacity(0.6)).frame(height: 1)
                Zoomed(scale: store.textScale) { room in
                    VStack(spacing: 0) {
                        HStack(spacing: 0) {
                            // every page in the brand: serif type, navy words (each graha keeps its colour)
                            Workspace().fontDesign(.serif).modifier(WorkspaceInk(reading: store.workspace == "Reading"))
                            if store.inspectorShown {
                                InspectorHandle()
                                // the explanations give way before the workspace does when text is large or the window narrow
                                Inspector().fontDesign(.serif).foregroundStyle(Ink.navy).background(Ink.ivory).frame(width: max(60, min(store.inspectorWidth, max(Store.inspectorNarrowest, room.width - 600))))
                            }
                        }
                        Rectangle().fill(Ink.champagne.opacity(0.6)).frame(height: 1)
                        TimeBar().background(Ink.parchment)
                    }
                }
            }
        }
        // the window's top bar in the brand: Deep Celestial Navy, with the name in spaced champagne gold
        .navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Text("SOL VEDIC").font(Ink.serif(22, .medium)).tracking(7).foregroundStyle(Ink.champagne).padding(.leading, 6).fixedSize()
            }
        }
        // the navy is the window's own ground, seen through a clear top bar: a colour given to the bar itself
        // was lost when the window was enlarged or made full screen, where macOS draws the bar apart
        .toolbarBackground(.hidden, for: .windowToolbar)
        .background(NavyWindow())
        .toolbarColorScheme(.dark, for: .windowToolbar)
        .overlay { if store.paletteShown { Palette(shown: $store.paletteShown, report: exportReport) } }
        .onChange(of: store.reportAsked) { _ in exportReport() }
        .overlay { if let about = store.explanation { Explained(about: about) } }
        .onAppear { store.readNatal() }
    }

    /// What the updater has to say: a newer build on its way, ready, or refused.
    @ViewBuilder private var updateBanner: some View {
        switch updater.state {
        case .idle: EmptyView()
        case .checking:
            banner("Looking for a newer build…", action: nil)
        case .current(let build):
            banner("Build \(build) is the latest.", action: ("Dismiss", { updater.state = .idle }))
        case .fetching(let build):
            banner("An update is available (build \(build)). Fetching it now…", action: nil)
        case .ready(let build):
            banner("Build \(build) is ready. It installs the next time Sol Vedic starts.", action: ("Restart now", { updater.restartNow() }))
        case .failed(let why):
            banner(why, action: ("Dismiss", { updater.state = .idle }))
        }
    }
    private func banner(_ words: String, action: (String, () -> Void)?) -> some View {
        HStack {
            Image(systemName: "arrow.down.circle").foregroundStyle(Ink.accent)
            Text(words)
            Spacer()
            if let action { Button(action.0, action: action.1) }
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .background(Ink.accent.opacity(0.12))
    }

    private func exportReport() {
        guard let birth = store.birth, let chart = store.chart else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.pdf]
        panel.nameFieldStringValue = "\(birth.name.isEmpty ? "Chart" : birth.name).pdf"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let engine = store.engine, now = Date()
        let transit = store.sky ?? (try? engine.chart(julianDay: now.timeIntervalSince1970 / 86400 + 2440587.5, latitude: store.here?.latitude ?? birth.latitude, longitude: store.here?.longitude ?? birth.longitude,
                                                      node: store.node, ayanamsa: store.ayanamsa, zoneHours: Double(store.skyZone.secondsFromGMT(for: now)) / 3600))
        if Report(birth: birth, chart: chart, transit: transit, transitZone: store.skyZone, transitPlace: store.skyPlace).write(to: url) { NSWorkspace.shared.open(url) } else { store.problem = "The report could not be written to \(url.path)." }
    }
}

/// One bar moves the whole desk: the moment under view, or, while rectifying, the birth time itself.
struct TimeBar: View {
    @EnvironmentObject var store: Store
    @State private var step = 86400.0
    @State private var playing = false
    /// how fast Play runs against its own pace for the chosen step
    @State private var speed = 1.0
    private let tick = Timer.publish(every: TimeBar.beat, on: .main, in: .common).autoconnect()
    static let beat = 0.2

    /// Play's own pace for each step, in seconds of chart time to one second of watching: fast enough that
    /// something moves, slow enough to follow. A minute's step plays an hour a second; a year's, two years.
    static func pace(step: Double, fine: Bool) -> Double {
        // rectifying a birth time is close work: five steps a second
        if fine { return step * 5 }
        switch step {
        case ..<5: return 10
        case ..<30: return 60
        case ..<120: return 3600
        case ..<1800: return 1200
        case ..<43200: return 86400
        case ..<300000: return 14 * 86400
        case ..<1500000: return 91 * 86400
        case ..<15000000: return 31557600
        default: return 2 * 31557600
        }
    }
    static func paceWords(_ seconds: Double) -> String {
        let units: [(Double, String)] = [(31557600, "year"), (2629800, "month"), (604800, "week"), (86400, "day"), (3600, "hour"), (60, "minute"), (1, "second")]
        let (size, name) = units.first { seconds >= $0.0 * 0.99 } ?? (1, "second")
        let count = seconds / size
        let number = count == count.rounded() ? String(Int(count)) : String(format: "%.1f", count)
        return "\(number) \(name)\(count == 1 ? "" : "s") a second"
    }

    private static let steps: [(name: String, seconds: Double)] = [("1 minute", 60), ("1 hour", 3600), ("1 day", 86400), ("1 week", 604800), ("1 month", 2629800), ("1 year", 31557600)]
    private static let fineSteps: [(name: String, seconds: Double)] = [("1 second", 1), ("10 seconds", 10), ("1 minute", 60), ("4 minutes", 240)]

    private var label: String {
        let format = Date.FormatStyle(date: .abbreviated, time: .standard, timeZone: store.zone)
        if store.rectifying {
            let shifted = store.birth?.moment?.addingTimeInterval(store.rectify)
            return "Birth time \(shifted?.formatted(format) ?? "")  (\(store.rectify >= 0 ? "+" : "−")\(Int(abs(store.rectify)) / 60)m \(Int(abs(store.rectify)) % 60)s)"
        }
        guard let moment = store.moment else { return "At the birth · \(store.birth?.moment?.formatted(format) ?? "")" }
        let age = store.chart.map { Vimshottari.span(days: moment.timeIntervalSince1970 / 86400 + 2440587.5 - $0.jd) } ?? ""
        return "\(moment.formatted(format)) · age \(age)"
    }

    var body: some View {
        let steps = store.rectifying ? Self.fineSteps : Self.steps
        VStack(spacing: 4) {
        if store.showHelp { Text(Help.timeBar).font(Ink.serif(12).italic()).foregroundStyle(Ink.navy.opacity(0.85)).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading) }
        // the moment has a line of its own, so no control can crowd it out; gold stars and rules stand either side
        HStack(spacing: 12) {
            Rectangle().fill(Ink.champagne).frame(width: 46, height: 1)
            Image(systemName: "sparkle").font(.system(size: 15)).foregroundStyle(Ink.champagne)
            Text(label).font(Ink.serif(16, .semibold)).foregroundStyle(Ink.navy).monospacedDigit().lineLimit(1)
            Image(systemName: "sparkle").font(.system(size: 15)).foregroundStyle(Ink.champagne)
            Rectangle().fill(Ink.champagne).frame(width: 46, height: 1)
        }
        .frame(maxWidth: .infinity, alignment: .center)
            .help("The moment every card is showing, on the birthplace's clock")
        HStack(spacing: 8) {
            // Birth and Now as one pill: the side in force is navy
            HStack(spacing: 0) {
                Button("Birth") { playing = false; store.goBirth() }.disabled(store.atBirth && !store.rectifying)
                    .buttonStyle(Segment(chosen: store.atBirth))
                    .help("Return to the birth chart alone")
                Button("Now") { playing = false; store.goNow() }
                    .buttonStyle(Segment(chosen: !store.atBirth))
                    .help("Lay the present sky over the birth chart")
            }
            .padding(2)
            .background(Capsule().fill(Ink.ivory)).overlay(Capsule().stroke(Ink.champagne.opacity(0.9), lineWidth: 1))
            Spacer().frame(width: 6)
            Button { store.step(seconds: -step) } label: { Image(systemName: "chevron.left") }.buttonStyle(BrandButton(square: true)).accessibilityLabel("Step back").help("Step back by the chosen amount (⌘←)")
                .keyboardShortcut(.leftArrow, modifiers: .command)
            Picker("Step", selection: $step) { ForEach(steps, id: \.seconds) { Text($0.name).tag($0.seconds) } }.labelsHidden().frame(width: 120).tint(Ink.navy)
                .help("How far each step moves")
            Button { store.step(seconds: step) } label: { Image(systemName: "chevron.right") }.buttonStyle(BrandButton(square: true)).accessibilityLabel("Step forward").help("Step forward by the chosen amount (⌘→)")
                .keyboardShortcut(.rightArrow, modifiers: .command)
            Button { playing.toggle() } label: { Image(systemName: playing ? "pause.fill" : "play.fill").foregroundStyle(Ink.gold) }.buttonStyle(BrandButton(square: true)).accessibilityLabel(playing ? "Pause" : "Play")
                .help(playing ? "Stop" : "Move forward steadily and watch the charts change: \(TimeBar.paceWords(TimeBar.pace(step: step, fine: store.rectifying) * speed))")
            Picker("Play speed", selection: $speed) {
                Text("¼×").tag(0.25); Text("½×").tag(0.5); Text("1×").tag(1.0); Text("2×").tag(2.0); Text("4×").tag(4.0); Text("10×").tag(10.0)
            }
            .labelsHidden().frame(width: 62).tint(Ink.navy)
            .help("How fast Play runs. At 1× the pace suits the step: \(TimeBar.paceWords(TimeBar.pace(step: step, fine: store.rectifying))). Now: \(TimeBar.paceWords(TimeBar.pace(step: step, fine: store.rectifying) * speed)).")
            Spacer(minLength: 4)
            if store.rectifying {
                Button("Apply") { playing = false; store.applyRectify(); store.rectifying = false }.disabled(store.rectify == 0).buttonStyle(BrandButton(filled: true))
                    .help("Write this time into the birth data")
                Button("Discard") { playing = false; store.rectify = 0; store.rectifying = false }.buttonStyle(BrandButton())
            } else {
                Button("Rectify") { playing = false; store.goBirth(); store.rectifying = true }.buttonStyle(BrandButton())
                    .help("Step the birth time itself in seconds and minutes and watch every card change")
            }
            // kept here, not in the window's toolbar, where the workspace tabs can crowd them out of sight
            Button { store.paletteShown = true } label: { Label("Search", systemImage: "magnifyingglass") }.buttonStyle(BrandButton())
                .keyboardShortcut("k", modifiers: .command)
                .help("Type to add a card, switch workspace, change a setting, or ask what a word means (⌘K)")
            Button { store.showHelp.toggle() } label: {
                Text("?").font(Ink.serif(16, .semibold)).foregroundStyle(store.showHelp ? Ink.ivory : Ink.navy)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(store.showHelp ? Ink.navy : Ink.ivory))
                    .overlay(Circle().stroke(Ink.navy, lineWidth: store.showHelp ? 0 : 1.2))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
                .accessibilityLabel(store.showHelp ? "Hide explanations" : "Show explanations")
                .help(store.showHelp ? "Hide the explanations on each card and in the inspector" : "Show an explanation on each card and in the inspector")
        }
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
        .onReceive(tick) { _ in if playing { store.step(seconds: TimeBar.pace(step: step, fine: store.rectifying) * speed * TimeBar.beat) } }
        .onChanged(of: store.rectifying) { step = store.rectifying ? 60 : 86400 }
    }
}

/// Makes the window's own ground Deep Celestial Navy and its title bar clear, so the top bar is navy at
/// every size of window, full screen included.
struct NavyWindow: NSViewRepresentable {
    final class Probe: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.titlebarAppearsTransparent = true
            window.backgroundColor = NSColor(srgbRed: 0x1E / 255.0, green: 0x29 / 255.0, blue: 0x40 / 255.0, alpha: 1)
        }
    }
    func makeNSView(context: Context) -> NSView { Probe() }
    func updateNSView(_ view: NSView, context: Context) {}
}

/// One half of the Birth and Now pill: navy when it is the one in force.
struct Segment: ButtonStyle {
    var chosen: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Ink.serif(14, chosen ? .semibold : .regular))
            .foregroundStyle(chosen ? Ink.ivory : Ink.navy)
            .padding(.horizontal, 16).padding(.vertical, 5)
            .background(Capsule().fill(chosen ? Ink.navy : configuration.isPressed ? Ink.softParchment : Color.clear))
            .contentShape(Capsule())
    }
}

/// Type to do anything: add a card, go to a workspace, change a setting.
struct Palette: View {
    @EnvironmentObject var store: Store
    @Binding var shown: Bool
    var report: () -> Void
    @State private var query = ""
    @FocusState private var focused: Bool
    /// where each listed command stands in the window: read by the palette's click witness
    static var spots: [String: CGRect] = [:]

    private struct Command: Identifiable {
        let id: String
        let title: String
        let keywords: String
        let run: () -> Void
    }

    private var commands: [Command] {
        var list: [Command] = Store.workspaces.map { name in Command(id: "ws-\(name)", title: "Go to \(name)", keywords: "workspace", run: { store.workspace = name }) }
        list += Catalog.all.map { card in Command(id: "add-\(card.id)", title: "Add \(card.title)", keywords: card.keywords + " card", run: { store.addCard(card.id) }) }
        // looking something up: a term opens the glossary on it; a graha, sign or house is picked
        list += Glossary.basics.map { entry in Command(id: "what-\(entry.term)", title: "What is \(entry.term)?", keywords: "glossary explain meaning define", run: { store.lookedUp = entry.term }) }
        list += Lore.yogaNames.map { name in Command(id: "what-\(name)", title: "What is \(name)?", keywords: "yoga explain meaning define result", run: { store.lookedUp = name }) }
        list += ["Su", "Mo", "Ma", "Me", "Ju", "Ve", "Sa", "Ra", "Ke"].map { code in Command(id: "pick-\(code)", title: "Show \(Names.lords[code] ?? code)", keywords: "graha planet pick " + (store.chart?.graha(code)?.name ?? ""), run: { store.pick = .graha(code) }) }
        list += (0..<12).map { sign in Command(id: "pick-sign-\(sign)", title: "Show \(Names.rashi(sign))", keywords: "sign rasi pick", run: { store.pick = .sign(sign) }) }
        if let chart = store.chart {
            list += (1...12).map { house in Command(id: "pick-house-\(house)", title: "Show the \(Chart.ordinal(house)) house (\(Lore.houseNames[house - 1].lowercased()))", keywords: "house bhava \(house) pick", run: { store.pick = .sign(chart.sign(ofHouse: house)) }) }
        }
        list += PublicCharts.all.map { entry in Command(id: "public-\(entry.key)", title: "Add a public chart: \(entry.birth.name)", keywords: "example famous celebrity notable horoscopes sample test public", run: { store.addPublic(entry.key) }) }
        list.append(Command(id: "minutes", title: store.chartMinutes ? "Charts: write the degree only" : "Charts: write the degree and minutes", keywords: "degree minutes arc chart labels busy", run: { store.chartMinutes.toggle() }))
        list += ChartStyle.allCases.map { style in Command(id: "style-\(style.rawValue)", title: "\(style.rawValue) charts", keywords: "style chart form", run: { store.style = style }) }
        list += [
            Command(id: "text-larger", title: "Larger text", keywords: "font size bigger zoom in", run: { store.textScale = Store.textScales.first { $0.scale > store.textScale }?.scale ?? store.textScale }),
            Command(id: "text-smaller", title: "Smaller text", keywords: "font size zoom out", run: { store.textScale = Store.textScales.last { $0.scale < store.textScale }?.scale ?? store.textScale }),
            Command(id: "ay-lahiri", title: "Lahiri ayanamsa", keywords: "chitrapaksha", run: { store.ayanamsa = "lahiri" }),
            Command(id: "ay-truecitra", title: "True Chitra ayanamsa", keywords: "citra spica", run: { store.ayanamsa = "truecitra" }),
            Command(id: "ay-raman", title: "B.V. Raman ayanamsa", keywords: "raman notable horoscopes", run: { store.ayanamsa = "raman" }),
            Command(id: "node-mean", title: "Mean node", keywords: "rahu ketu", run: { store.node = "mean" }),
            Command(id: "node-true", title: "True node", keywords: "rahu ketu", run: { store.node = "true" }),
            Command(id: "t-now", title: "Go to now", keywords: "time transit today", run: { store.goNow() }),
            Command(id: "t-birth", title: "Go to the birth", keywords: "time natal", run: { store.goBirth() }),
            Command(id: "rectify", title: "Rectify the birth time", keywords: "adjust", run: { store.goBirth(); store.rectifying = true }),
            Command(id: "report", title: "Write the report (PDF)…", keywords: "print export", run: report),
            Command(id: "tour", title: "Walk through this chart", keywords: "guide tour tutorial learn teach steps walkthrough start begin how to read", run: { store.tour(to: 0) }),
            Command(id: "guidance-learning", title: "Guidance: Learning (plain words on each card)", keywords: "help level beginner new explain", run: { store.guidance = "learning" }),
            Command(id: "guidance-familiar", title: "Guidance: Familiar (method and conventions on each card)", keywords: "help level expert advanced method", run: { store.guidance = "familiar" }),
            Command(id: "help", title: store.showHelp ? "Hide explanations" : "Show explanations", keywords: "help tips learn beginner", run: { store.showHelp.toggle() }),
            Command(id: "sample-1", title: "Add a sample chart: New Delhi, 1 January 2000", keywords: "example explore demo", run: { store.addSample("New Delhi 2000", date: "2000-01-01", time: "17:30:00", zone: "Asia/Kolkata", place: "New Delhi, India", latitude: 28.6139, longitude: 77.209) }),
            Command(id: "sample-2", title: "Add a sample chart: London, 21 June 1990", keywords: "example explore demo", run: { store.addSample("London 1990", date: "1990-06-21", time: "06:00:00", zone: "Europe/London", place: "London, United Kingdom", latitude: 51.5074, longitude: -0.1278) }),
            Command(id: "sample-3", title: "Add a sample chart: New York, 5 November 1985", keywords: "example explore demo", run: { store.addSample("New York 1985", date: "1985-11-05", time: "22:15:00", zone: "America/New_York", place: "New York, United States", latitude: 40.7128, longitude: -74.006) }),
            Command(id: "new", title: "New chart", keywords: "birth person add", run: { store.add() }),
            Command(id: "birth", title: "Edit birth data (name, date, time, place)", keywords: "entry form edit change", run: { store.editBirth() }),
            Command(id: "reset", title: "Restore this workspace's standard cards", keywords: "reset layout", run: { store.resetLayout() }),
        ]
        return list
    }

    private var matches: [Command] {
        let words = query.lowercased().split(separator: " ")
        return commands.filter { command in
            let text = (command.title + " " + command.keywords).lowercased()
            return words.allSatisfy { text.contains($0) }
        }
    }

    private func run(_ command: Command) { command.run(); shown = false }

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.opacity(0.25).ignoresSafeArea().onTapGesture { shown = false }
            VStack(alignment: .leading, spacing: 0) {
                TextField("Type what you want: d9, kp, north, true chitra, now, report…", text: $query)
                    .textFieldStyle(.plain).font(.title3).padding(12)
                    .focused($focused)
                    .onSubmit { if let first = matches.first { run(first) } }
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(matches.prefix(14).enumerated()), id: \.element.id) { index, command in
                            // the whole row takes the click itself, so none falls through to the dimmed desk behind
                            HStack { Text(command.title); Spacer(); if index == 0 { Text("return").font(.caption).foregroundStyle(.secondary) } }
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(index == 0 ? Ink.accent.opacity(0.15) : Color.clear)
                                .contentShape(Rectangle())
                                .onTapGesture { run(command) }
                                .accessibilityAddTraits(.isButton)
                                .background(GeometryReader { geo in
                                    let place = geo.frame(in: .global)
                                    Color.clear.onAppear { Palette.spots[command.id] = place }.onChanged(of: place) { Palette.spots[command.id] = geo.frame(in: .global) }
                                })
                        }
                        if matches.isEmpty { Text("Nothing matches. Try a card's name, a varga such as d10, or a setting.").foregroundStyle(.secondary).padding(12) }
                    }
                }
                .frame(maxHeight: 360)
            }
            .frame(width: 520)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .windowBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.15)))
            // a click on the panel itself stays with the panel
            .contentShape(RoundedRectangle(cornerRadius: 12)).onTapGesture { }
            .padding(.top, 60)
        }
        .onAppear { focused = true; query = store.paletteSeed; store.paletteSeed = "" }
        .onExitCommand { shown = false }
    }
}

struct SettingsView: View {
    @AppStorage("enginePath") private var enginePath = Engine.defaultRoot
    @AppStorage("kernelPath") private var kernelPath = Engine.defaultKernel

    var body: some View {
        Form {
            TextField("form-jyotish folder", text: $enginePath)
            TextField("coherence-kernel folder", text: $kernelPath)
            Text(Engine.payload == nil ? "The engine is Form: the kernel's fkwu runs engine/chart-run.bml from the form-jyotish folder."
                 : "This app carries its own engine; the two folders above are used only when it is run from source.")
                .font(.footnote).foregroundStyle(.secondary)
            Text(Updater.build.map { "Build \($0). Updates come from github.com/\(Updater.repository) and install when the app restarts." } ?? "Run from source: no updates are fetched.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 560)
    }
}

/// How every chart is drawn and reckoned: always in sight at the foot of the sidebar.
struct ChartSettings: View {
    @EnvironmentObject var store: Store
    @EnvironmentObject var updater: Updater

    /// A setting written only when the choice differs: a picker that hands back the value it was given
    /// must not set the whole desk recalculating.
    private func only<V: Equatable>(_ path: ReferenceWritableKeyPath<Store, V>) -> Binding<V> {
        Binding(get: { store[keyPath: path] }, set: { if $0 != store[keyPath: path] { store[keyPath: path] = $0 } })
    }

    /// What the updater has to say, here in the sidebar: the desk itself never moves for it.
    @ViewBuilder private var notice: some View {
        switch updater.state {
        case .idle: EmptyView()
        case .checking: Text("Looking for a newer build…").font(.caption).foregroundStyle(.secondary)
        case .current(let build): Text("Build \(build) is the latest.").font(.caption).foregroundStyle(.secondary)
        case .fetching(let build): Text("Fetching build \(build)…").font(.caption).foregroundStyle(.secondary)
        case .ready(let build):
            VStack(alignment: .leading, spacing: 3) {
                Text("Build \(build) is ready. It installs at the next start.").font(.caption).fixedSize(horizontal: false, vertical: true)
                Button("Restart now") { updater.restartNow() }
            }
        case .failed(let why):
            Text(why).font(.caption).foregroundStyle(Ink.ochre).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func row<Content: View>(_ title: String, _ help: String, @ViewBuilder _ picker: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.caption).foregroundStyle(Ink.gold)
            picker().labelsHidden().frame(maxWidth: .infinity, alignment: .leading)
        }
        .help(help)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button { store.add() } label: { Label("New chart", systemImage: "plus") }.buttonStyle(BrandButton(small: true))
            Button { store.editBirth() } label: { Label("Birth data", systemImage: "pencil") }.buttonStyle(BrandButton(small: true)).disabled(store.birth == nil)
                .help("Open the form with this chart's name, date, time and place")
            Button { store.reportAsked += 1 } label: { Label("Report (PDF)", systemImage: "doc.richtext") }.buttonStyle(BrandButton(small: true)).disabled(store.chart == nil)
                .help("Write this chart's report as a PDF: charts, tables, each graha weighed, the yogas and the dashas")
            Button { updater.check(byHand: true) } label: { Label("Check for updates", systemImage: "arrow.down.circle") }.buttonStyle(BrandButton(small: true))
            // the running build, in plain sight beside the button that asks for a newer one
            Text((Bundle.main.infoDictionary?["CFBundleVersion"] as? String).map { "This is build \($0)" } ?? "Running from source")
                .font(.callout).foregroundStyle(Ink.navy.opacity(0.8)).help("The build of Sol Vedic that is running")
            notice
                .help("Ask GitHub now whether a newer build is published. A newer build is fetched and installs at the next start.")
                .help("Add a chart for another person or moment")
            Rectangle().fill(Ink.champagne.opacity(0.6)).frame(height: 1)
            row("Guidance", "Learning: plain words on each card. Familiar: how each card is reached and which conventions it follows. Off: no words on the cards; the ? on each card and ⌘K still explain.") {
                Picker("Guidance", selection: Binding(get: { store.guidance }, set: { store.guidance = $0 })) { Text("Learning").tag("learning"); Text("Familiar").tag("familiar"); Text("Off").tag("off") }
            }
            row("Text size", "How large the charts, tables and words are drawn.") {
                Picker("Text size", selection: only(\.textScale)) { ForEach(Store.textScales, id: \.scale) { Text($0.name).tag($0.scale) } }
            }
            row("Chart style", "South Indian charts keep the signs in place; North Indian charts keep the houses in place.") {
                Picker("Chart style", selection: only(\.style)) { ForEach(ChartStyle.allCases) { Text($0.rawValue).tag($0) } }
            }
            row("Degrees in charts", "How each graha's place is written in the Rasi and Transit charts: the degree alone, or the degree and the minutes of arc. Choose the degree alone if a chart reads too busy.") {
                Picker("Degrees in charts", selection: only(\.chartMinutes)) { Text("Degree and minutes").tag(true); Text("Degree only").tag(false) }
            }
            row("Ayanamsa (this chart)", "Kept with the chart on the desk. The gap between the tropical zodiac of the seasons and the sidereal zodiac of the stars. Lahiri is India's official value; True Chitra fixes the star Spica at the start of Tula (Libra); B.V. Raman's is about 1 degree 27 minutes smaller.") {
                Picker("Ayanamsa", selection: only(\.ayanamsa)) {
                    ForEach(["lahiri", "truecitra", "raman"], id: \.self) { Text(Names.ayanamsas[$0] ?? $0).tag($0) }
                }
            }
            row("Rahu and Ketu (this chart)", "Kept with the chart on the desk. The mean node moves evenly; the true node follows the Moon's orbit as it wobbles. Most almanacs use the mean node.") {
                Picker("Node", selection: only(\.node)) { Text("Mean node").tag("mean"); Text("True node").tag("true") }
            }
        }
        .controlSize(.small)
        .padding(.horizontal, 10).padding(.bottom, 8)
    }
}

/// Draws its content larger or smaller as one piece: text, tables and charts keep their proportions, and
/// the content is laid out in the room the scale leaves it.
struct Zoomed<Content: View>: View {
    var scale: Double
    /// the content is handed the room it has, measured in its own units
    @ViewBuilder var content: (CGSize) -> Content
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { geo in
            content(CGSize(width: geo.size.width / scale, height: geo.size.height / scale))
                .frame(width: geo.size.width / scale, height: geo.size.height / scale)
                .environment(\.displayScale, displayScale * max(1, scale))
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
        }
    }
}


/// Navy words on every page. On the Reading page the secondary text is darkened too, for long reading on screen.
struct WorkspaceInk: ViewModifier {
    let reading: Bool
    func body(content: Content) -> some View {
        if reading { content.foregroundStyle(Ink.navy, Ink.navy.opacity(0.88)) } else { content.foregroundStyle(Ink.navy) }
    }
}
