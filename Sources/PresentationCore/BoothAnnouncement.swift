import Foundation

/// The service the booth publishes so a phone can find it without an address.
public enum BoothAnnouncement {
    public static let serviceType = "_presentationapp._tcp."

    public static func text(name: String) -> [String: String] {
        ["app": "presentation", "name": name]
    }

    public static func service(name: String, host: String, port: Int) -> BonjourService {
        BonjourService(name: name, type: serviceType, host: host, port: port, txt: text(name: name))
    }

    public static func endpoint(name: String, host: String, port: Int, token: String?) -> RemoteEndpoint? {
        BonjourEndpoint.make(from: service(name: name, host: host, port: port), token: token)
    }
}

#if os(macOS)
public final class BoothAdvertiser: NSObject, NetServiceDelegate {
    private var service: NetService?
    public private(set) var published = false

    public override init() { super.init() }

    public func start(name: String, port: Int) {
        stop()
        let net = NetService(domain: "local.", type: BoothAnnouncement.serviceType, name: name, port: Int32(port))
        let record = BoothAnnouncement.text(name: name).mapValues { Data($0.utf8) }
        net.setTXTRecord(NetService.data(fromTXTRecord: record))
        net.delegate = self
        net.schedule(in: .main, forMode: .common)
        net.publish()
        service = net
    }

    public func stop() {
        service?.stop()
        service = nil
        published = false
    }

    public func netServiceDidPublish(_ sender: NetService) {
        published = true
    }
}
#endif
