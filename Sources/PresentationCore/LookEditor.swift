import Foundation

// Written by the Mac worker (pa16-swift-look-editor).
public struct LookDraft: Equatable {
    public var name: String
    public var outputs: [String: String]

    public init(name: String, outputs: [String: String]) {
        self.name = name
        self.outputs = outputs
    }
}

public enum LookEditor {
    public static func problems(_ draft: LookDraft, existingNames: [String], presets: [String]) -> [String] {
        var errors: [String] = []
        
        // Check name
        let trimmedName = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedName.isEmpty {
            errors.append("Name is required")
        } else {
            let lowercasedName = trimmedName.lowercased()
            for existingName in existingNames {
                if existingName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == lowercasedName {
                    errors.append("A Look named \"\(trimmedName)\" already exists")
                    break
                }
            }
        }
        
        // Check outputs
        if draft.outputs.isEmpty {
            errors.append("Pick a preset for at least one output")
        } else {
            for output in draft.outputs.keys.sorted() {
                if let preset = draft.outputs[output], !presets.contains(preset) {
                    errors.append("Unknown preset \"\(preset)\" for \(output)")
                }
            }
        }
        
        return errors
    }
}
