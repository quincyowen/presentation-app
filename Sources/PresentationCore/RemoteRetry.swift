import Foundation

// Written by the PC worker (pa11-swift-remote-retry-delay).
public enum RemoteRetry {
    public static func delay(afterFailures failures: Int) -> Double {
        guard failures > 0 else { return 0 }
        var delay = 0.5
        for _ in 1..<failures {
            delay *= 2
            if delay >= 8 {
                return 8
            }
        }
        return delay
    }
}
