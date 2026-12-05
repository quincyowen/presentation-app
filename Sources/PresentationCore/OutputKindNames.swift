import Foundation

// Written by the PC worker (pa11-swift-output-kind-names).
public enum OutputKindNames {
    public static func canonical(_ text: String?) -> String? {
        let normalizedText = (text ?? "").lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "").replacingOccurrences(of: "_", with: "")
        
        switch normalizedText {
        case "ndi", "ndifull":
            return "ndiFull"
        case "ndihx3", "hx3", "hx", "ndihx":
            return "ndiHX3"
        case "virtual", "virtualoutput":
            return "virtualOutput"
        case "display", "screen", "physicaldisplay", "hdmi":
            return "physicalDisplay"
        case "window":
            return "window"
        case "decklink", "decklinksdi":
            return "decklink"
        case "aja", "ajasdi":
            return "aja"
        case "airplay", "appletv":
            return "airPlay"
        default:
            return nil
        }
    }
}
