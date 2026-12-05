import Foundation

/// Watches for the booth's `_presentationapp._tcp` advertisement and fills in the address.
final class RemoteFinder: NSObject, NetServiceBrowserDelegate, NetServiceDelegate {
    private let browser = NetServiceBrowser()
    private var pending: [NetService] = []
    private weak var session: RemoteSession?

    func start(_ session: RemoteSession) {
        self.session = session
        browser.delegate = self
        browser.schedule(in: .main, forMode: .common)
        browser.searchForServices(ofType: BoothAnnouncement.serviceType, inDomain: "local.")
    }

    func stop() {
        browser.stop()
        pending.removeAll()
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        service.delegate = self
        pending.append(service)
        service.resolve(withTimeout: 5)
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        pending.removeAll { $0 == service }
        Task { @MainActor in
            guard let session else { return }
            session.discovered = BonjourDirectory.remove(session.discovered, name: service.name, type: service.type, domain: service.domain)
        }
    }

    func netServiceDidResolveAddress(_ sender: NetService) {
        let host = sender.hostName ?? ""
        let port = sender.port
        let txt = NetService.dictionary(fromTXTRecord: sender.txtRecordData() ?? Data()).compactMapValues { String(data: $0, encoding: .utf8) }
        var record = txt
        if record["app"] == nil { record["app"] = "presentation" }
        let service = BonjourService(name: sender.name, type: sender.type, domain: sender.domain, host: host, port: port, txt: record)
        Task { @MainActor in
            session?.noteDiscovery(service)
        }
    }
}
