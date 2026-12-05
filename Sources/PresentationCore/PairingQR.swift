import Foundation

/// Picks a booth address a phone can reach. Loopback is only the fallback.
public enum LanAddress {
    public static func choose(_ addresses: [String]) -> String {
        let usable = addresses.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { address in
            !address.isEmpty && address != "0.0.0.0" && !address.hasPrefix("127.")
        }
        return usable.first ?? "127.0.0.1"
    }

    public static func current() -> String {
        #if os(macOS) || os(iOS)
        var found: [String] = []
        var pointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&pointer) == 0, let first = pointer else { return "127.0.0.1" }
        defer { freeifaddrs(first) }
        var cursor: UnsafeMutablePointer<ifaddrs>? = first
        while let interface = cursor {
            let flags = Int32(interface.pointee.ifa_flags)
            if flags & IFF_UP != 0, flags & IFF_LOOPBACK == 0, let address = interface.pointee.ifa_addr, address.pointee.sa_family == UInt8(AF_INET) {
                var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(address, socklen_t(address.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                    found.append(String(cString: host))
                }
            }
            cursor = interface.pointee.ifa_next
        }
        return choose(found)
        #else
        return "127.0.0.1"
        #endif
    }
}

#if canImport(CoreImage)
import CoreImage
import ImageIO
import UniformTypeIdentifiers

public enum PairingQR {
    public static func png(for text: String, scale: Int = 8) -> Data? {
        guard !text.isEmpty, let message = text.data(using: .utf8), let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(message, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let factor = CGFloat(max(1, scale))
        let scaled = output.transformed(by: CGAffineTransform(scaleX: factor, y: factor))
        let context = CIContext(options: [.useSoftwareRenderer: true])
        guard let image = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    public static func read(_ png: Data) -> String? {
        guard let image = CIImage(data: png) else { return nil }
        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        let features = detector?.features(in: image) as? [CIQRCodeFeature]
        return features?.first?.messageString
    }
}
#endif
