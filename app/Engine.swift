import Foundation

struct EngineFailure: LocalizedError {
    var message: String
    var errorDescription: String? { message }
}

/// The door to the Form engine: one line in, one JSON line out, run by the kernel's `fkwu`.
struct Engine {
    /// This repo: holds `engine/` and `data/`.
    var root: URL
    /// A coherence-kernel checkout: holds `fkwu`, `form/` and `runtime/`.
    var kernel: URL

    static let defaultRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().path
    static let defaultKernel = URL(fileURLWithPath: defaultRoot).deletingLastPathComponent().appendingPathComponent("coherence-kernel").path

    private var fkwu: URL { kernel.appendingPathComponent("fkwu") }

    /// A built app carries its own engine: the `fkwu` runtime, the engine's compiled image and the ephemeris,
    /// under Resources/payload. With that present, no kernel checkout and no source are needed.
    static let payload: URL? = {
        guard let found = Bundle.main.resourceURL?.appendingPathComponent("payload"),
              FileManager.default.isExecutableFile(atPath: found.appendingPathComponent("\(processor)/fkwu").path) else { return nil }
        return found
    }()

    /// The processor this copy of the app runs as. The payload holds a runtime and its images for each:
    /// an image runs only under the runtime build that wrote it.
    #if arch(x86_64)
    static let processor = "x86_64"
    #else
    static let processor = "arm64"
    #endif

    /// Where the carried engine runs: a writable folder outside the bundle, so the runtime's scratch files
    /// never touch the signed app. The image is copied in when it differs; the ephemeris is linked.
    private static func runFolder(for payload: URL) throws -> URL {
        let files = FileManager.default
        let folder = files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("FormJyotish/run")
        try files.createDirectory(at: folder.appendingPathComponent("engine"), withIntermediateDirectories: true)
        // two readings may arrive at once: each image is copied aside and moved into place in one step
        for door in ["chart-run", "transit-run"] {
            let image = folder.appendingPathComponent("engine/\(door).bml.fkb"), source = payload.appendingPathComponent("\(processor)/engine/\(door).bml.fkb")
            if !files.contentsEqual(atPath: image.path, andPath: source.path) {
                let aside = folder.appendingPathComponent("engine/arriving-\(UUID().uuidString)")
                try files.copyItem(at: source, to: aside)
                if files.fileExists(atPath: image.path) { _ = try files.replaceItemAt(image, withItemAt: aside) } else if (try? files.moveItem(at: aside, to: image)) == nil { try? files.removeItem(at: aside) }
            }
        }
        let data = folder.appendingPathComponent("data")
        if (try? files.destinationOfSymbolicLink(atPath: data.path)) != payload.appendingPathComponent("data").path {
            // two readings may arrive at once here too: the link is made aside and renamed into place, which
            // replaces an older link in one step, so neither reading finds the name taken or missing
            let aside = folder.appendingPathComponent("data-arriving-\(UUID().uuidString)")
            try files.createSymbolicLink(at: aside, withDestinationURL: payload.appendingPathComponent("data"))
            if rename(aside.path, data.path) != 0 {
                // something other than a link holds the name (a folder left by hand): clear it and try once more
                try? files.removeItem(at: data)
                if rename(aside.path, data.path) != 0 {
                    try? files.removeItem(at: aside)
                    if (try? files.destinationOfSymbolicLink(atPath: data.path)) != payload.appendingPathComponent("data").path {
                        throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: data.path])
                    }
                }
            }
        }
        return folder
    }

    /// The kernel compiles BML against its own `form/` and `runtime/` trees, read from the working
    /// directory; they stand in this repo as links to the kernel checkout.
    private func prepare() throws {
        let files = FileManager.default
        guard files.isExecutableFile(atPath: fkwu.path) else {
            throw EngineFailure(message: "No fkwu at \(fkwu.path). Set the coherence-kernel folder in Settings.")
        }
        guard files.fileExists(atPath: root.appendingPathComponent("engine/chart-run.bml").path) else {
            throw EngineFailure(message: "No engine at \(root.path). Set the form-jyotish folder in Settings.")
        }
        guard files.fileExists(atPath: root.appendingPathComponent("data/de440s.bsp").path) else {
            throw EngineFailure(message: "The ephemeris data/de440s.bsp is absent. The README says where it comes from.")
        }
        for name in ["form", "runtime"] {
            let link = root.appendingPathComponent(name)
            if !files.fileExists(atPath: link.path) {
                try? files.removeItem(at: link)
                try files.createSymbolicLink(at: link, withDestinationURL: kernel.appendingPathComponent(name))
            }
        }
    }

    func chart(for birth: Birth, node: String, ayanamsa: String) throws -> Chart {
        guard let jd = birth.julianDay, let zone = birth.zoneHours else {
            throw EngineFailure(message: "The date reads as YYYY-MMM-DD (1971-Mar-11), the time as HH:MM:SS, and the zone as a name like Asia/Kolkata.")
        }
        return try chart(julianDay: jd, latitude: birth.latitude, longitude: birth.longitude, node: node, ayanamsa: ayanamsa, zoneHours: zone)
    }

    /// the ayanamsa the Vimshottari dasha is always timed by (the user's choice)
    static let dashaAyanamsa = "truecitra"
    /// `dasha` false skips the second reading for a chart that is only the sky of a moment (its periods are unused)
    func chart(julianDay: Double, latitude: Double, longitude: Double, node: String, ayanamsa: String, zoneHours: Double, dasha: Bool = true) throws -> Chart {
        var made = try JSONDecoder().decode(Chart.self, from: run(door: "chart-run", line: String(format: "%.9f %.6f %.6f %@ %@ %.4f", julianDay, latitude, longitude, node, ayanamsa, zoneHours)))
        // the user's rule: the Vimshottari dasha is always timed from the True Chitra Moon, whatever ayanamsa the chart
        // is read in; everything else keeps the chart's own ayanamsa (Lahiri by default)
        if dasha, ayanamsa != Engine.dashaAyanamsa {
            let citra = try JSONDecoder().decode(Chart.self, from: run(door: "chart-run", line: String(format: "%.9f %.6f %.6f %@ %@ %.4f", julianDay, latitude, longitude, node, Engine.dashaAyanamsa, zoneHours)))
            made.dasha = citra.dasha
        }
        // only the yogas Light on Life names are read anywhere in the app
        made.nabhasa = made.yogas.filter { $0.group == "Nabhasa" }
        made.yogas = made.yogas.filter { $0.group != "Nabhasa" && !Lore.yogaBeyondBook($0.name) }
        return made
    }

    /// The dated events of the sky from a moment on: sign ingresses, stations, and crossings of the birth points.
    func transits(from julianDay: Double, days: Double, node: String, ayanamsa: String, natal: Chart) throws -> [TransitEvent] {
        let points = (natal.grahas.map(\.lon) + [natal.asc.lon]).map { String(format: "%.6f", $0) }.joined(separator: " ")
        struct Answer: Decodable { var events: [TransitEvent] }
        let line = String(format: "%.6f %.3f %@ %@ ", julianDay, days, node, ayanamsa) + points
        return try JSONDecoder().decode(Answer.self, from: run(door: "transit-run", line: line)).events.sorted { $0.jd < $1.jd }
    }

    /// One line into a door of the engine, one JSON line back.
    private func run(door: String, line: String) throws -> Data {
        let carried = Engine.payload
        if carried == nil { try prepare() }
        let errors = FileManager.default.temporaryDirectory.appendingPathComponent("form-jyotish-\(UUID().uuidString).err")
        FileManager.default.createFile(atPath: errors.path, contents: nil)
        defer { try? FileManager.default.removeItem(at: errors) }

        let process = Process()
        if let carried {
            process.executableURL = carried.appendingPathComponent("\(Engine.processor)/fkwu")
            process.arguments = ["engine/\(door).bml.fkb"]
            process.currentDirectoryURL = try Engine.runFolder(for: carried)
        } else {
            process.executableURL = fkwu
            process.arguments = ["engine/\(door).bml"]
            process.currentDirectoryURL = root
        }
        let input = Pipe(), output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = try FileHandle(forWritingTo: errors)
        try process.run()
        input.fileHandleForWriting.write(Data((line + "\n").utf8))
        try input.fileHandleForWriting.close()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        let text = String(decoding: data, as: UTF8.self)
        guard let json = text.split(separator: "\n").first(where: { $0.hasPrefix("{") }) else {
            let said = (try? String(contentsOf: errors, encoding: .utf8))?.split(separator: "\n").first.map(String.init) ?? "no output"
            throw EngineFailure(message: "The engine returned nothing (exit \(process.terminationStatus)): \(said)")
        }
        let bytes = Data(json.utf8)
        if let refusal = try? JSONDecoder().decode([String: String].self, from: bytes), let why = refusal["error"] {
            throw EngineFailure(message: why)
        }
        return bytes
    }
}
