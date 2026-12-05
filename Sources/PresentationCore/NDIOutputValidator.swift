import Foundation

// Written by the Mac worker (pa17b-swift-ndi-output-validator).
public enum NDIOutputValidator {
    public static func problems(name: String, width: Int, height: Int, fps: Double) -> [String] {
        var problems: [String] = []
        
        // Check name
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        if trimmedName.isEmpty {
            problems.append("Name is required")
        } else if trimmedName.count > 63 {
            problems.append("Name must be 63 characters or fewer")
        }
        
        // Check width
        if !sizeOK(width, 7680) {
            problems.append("Width must be an even number from 16 to 7680")
        }
        
        // Check height
        if !sizeOK(height, 4320) {
            problems.append("Height must be an even number from 16 to 4320")
        }
        
        // Check frame rate
        let validFPS = [23.976, 24, 25, 29.97, 30, 50, 59.94, 60]
        let isFPSValid = validFPS.contains { abs($0 - fps) < 0.001 }
        if !isFPSValid {
            problems.append("Frame rate is not supported")
        }
        
        return problems
    }
    
    private static func sizeOK(_ v: Int, _ maxV: Int) -> Bool {
        return v >= 16 && v <= maxV && v % 2 == 0
    }
}
