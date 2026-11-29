import Foundation

public enum InputBandwidth: String, CaseIterable {
    case highest
    case lowest
    
    public init(apiValue: String?) {
        let trimmedValue = (apiValue ?? "").trimmingCharacters(in: .whitespaces).lowercased()
        self = ["low", "lowest"].contains(trimmedValue) ? .lowest : .highest
    }
    
    public var ndiValue: Int32 {
        switch self {
        case .highest: return 100
        case .lowest: return 0
        }
    }
    
    public var label: String {
        switch self {
        case .highest: return "Full quality"
        case .lowest: return "Low quality (preview)"
        }
    }
}
