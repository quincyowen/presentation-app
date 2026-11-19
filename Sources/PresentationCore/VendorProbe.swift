import Foundation

public enum VendorDriverProbe {
    public static func deckLink() -> PluginProbeResult {
        probe(
            identifier: "decklink",
            displayName: "Blackmagic DeckLink",
            pathFragments: [
                "/Library/Frameworks/DeckLinkAPI.framework",
                "/Library/Application Support/Blackmagic Design/Blackmagic DeckLink",
                "/Library/Extensions/DeckLinkDriver.kext",
                "/Library/DriverExtensions",
            ],
            ioregNeedles: ["DeckLink", "BlackmagicIO"],
            missingNote: "Blackmagic DeckLink driver is not installed. SDI ports do not appear as macOS displays. Install Desktop Video to list the card, then link the DeckLink SDK to enable output and capture."
        )
    }

    public static func aja() -> PluginProbeResult {
        probe(
            identifier: "aja",
            displayName: "AJA",
            pathFragments: [
                "/Library/Frameworks/AJA.framework",
                "/Library/Application Support/AJA",
                "/Library/Extensions/AJADriver.kext",
            ],
            ioregNeedles: ["AJA", "Kona", "IoXT", "Io4K"],
            missingNote: "AJA driver is not installed. SDI ports do not appear as macOS displays. Install the AJA driver to list the card, then link the AJA SDK to enable output and capture."
        )
    }

    public static func all() -> [PluginProbeResult] {
        [deckLink(), aja()]
    }

    private static func probe(identifier: String, displayName: String, pathFragments: [String], ioregNeedles: [String], missingNote: String) -> PluginProbeResult {
        let fileManager = FileManager.default
        var foundPaths: [String] = []
        for path in pathFragments {
            if path.hasSuffix("DriverExtensions") {
                if let entries = try? fileManager.contentsOfDirectory(atPath: path) {
                    for entry in entries where entry.localizedCaseInsensitiveContains(identifier) || entry.localizedCaseInsensitiveContains(displayName) {
                        foundPaths.append(path + "/" + entry)
                    }
                }
            } else if fileManager.fileExists(atPath: path) {
                foundPaths.append(path)
            }
        }
        let ioregNames = matchingIOReg(needles: ioregNeedles)
        if foundPaths.isEmpty && ioregNames.isEmpty {
            return PluginProbeResult(
                identifier: identifier,
                displayName: displayName,
                available: false,
                note: missingNote,
                devices: [
                    PluginDeviceInfo(id: identifier, name: displayName, available: false, note: missingNote),
                ]
            )
        }
        let note = "Driver files were found, but this build does not link the vendor SDK. The card is listed so it is not mistaken for a macOS display. Output and capture stay unavailable until the SDK plugin is added."
        var devices = ioregNames.map {
            PluginDeviceInfo(id: "\(identifier).\($0)", name: $0, available: false, note: note)
        }
        if devices.isEmpty {
            devices = [PluginDeviceInfo(id: identifier, name: displayName, available: false, note: note + " Paths: \(foundPaths.joined(separator: ", "))")]
        }
        return PluginProbeResult(identifier: identifier, displayName: displayName, available: false, note: note, devices: devices)
    }

    private static func matchingIOReg(needles: [String]) -> [String] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/ioreg")
        process.arguments = ["-r", "-l", "-w", "0"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
        } catch {
            return []
        }
        process.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let text = String(data: data, encoding: .utf8) else { return [] }
        var names: [String] = []
        for line in text.split(separator: "\n") {
            let row = String(line)
            guard needles.contains(where: { row.localizedCaseInsensitiveContains($0) }) else { continue }
            if let name = row.split(separator: "<").last?.split(separator: ">").first.map(String.init) {
                let trimmed = name.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty && !names.contains(trimmed) && trimmed.count < 80 {
                    names.append(trimmed)
                }
            }
            if names.count >= 8 { break }
        }
        return names
    }
}
