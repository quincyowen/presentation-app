import AppKit
import PresentationCore
import SwiftUI

enum SnapshotLaunch {
    static func directory(arguments: [String] = CommandLine.arguments) -> String? {
        guard let index = arguments.firstIndex(of: "--snapshot"), arguments.indices.contains(index + 1) else { return nil }
        let path = arguments[index + 1]
        return path.isEmpty ? nil : path
    }
}

@MainActor
enum BoothSnapshots {
    static func write(to directory: String) throws {
        let folder = URL(fileURLWithPath: directory, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let catalog = DemoContent.catalog()
        let plan = CatalogPlan.make(from: catalog)
        var session = OperatorSession(plan: plan)
        if let index = plan.slides.firstIndex(where: { $0.itemTitle == "It Is Well with My Soul" }) {
            session.go(to: index)
        }
        let screen = BoothScreen(
            organization: catalog.organizationName,
            serviceTitle: catalog.serviceTitle,
            status: "Ready",
            items: BoothBuilder.items(catalog: catalog, currentItem: session.liveSlide?.itemIndex ?? 0),
            itemTitle: session.liveSlide?.itemTitle ?? "",
            thumbs: BoothBuilder.thumbs(plan: plan, item: session.liveSlide?.itemIndex ?? 0, liveIndex: session.liveIndex),
            live: BoothBuilder.liveModel(catalog: catalog, session: session),
            upcoming: BoothBuilder.nextModel(catalog: catalog, session: session),
            slidePosition: "Slide \(session.liveIndex + 1) of \(plan.slides.count)",
            audienceChoices: [BoothChoice(id: "", title: "Window")],
            audienceSelection: "",
            backgroundName: catalog.activeBackgroundID,
            backgrounds: catalog.backgrounds.map { BoothChoice(id: $0.id, title: $0.name) },
            onSelectItem: { _ in },
            onSelectSlide: { _ in },
            onBack: {},
            onNext: {},
            onClearWords: {},
            onClearBackground: {},
            onLogo: {},
            onClearAll: {},
            onAudience: { _ in },
            onBackground: { _ in }
        )
        try render(screen.frame(width: 1440, height: 900), to: folder.appendingPathComponent("operator.png"), size: CGSize(width: 1440, height: 900))
        let audience = AudienceFrame(model: BoothBuilder.liveModel(catalog: catalog, session: session))
        try render(audience.frame(width: 1920, height: 1080), to: folder.appendingPathComponent("audience.png"), size: CGSize(width: 1920, height: 1080))
    }

    private static func render<V: View>(_ view: V, to url: URL, size: CGSize) throws {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.proposedSize = ProposedViewSize(width: size.width, height: size.height)
        renderer.scale = 1
        renderer.isOpaque = true
        guard let image = renderer.nsImage,
              let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            throw SnapshotError.unreadable
        }
        try png.write(to: url)
    }
}

private enum SnapshotError: LocalizedError {
    case unreadable
    var errorDescription: String? { "Could not render the snapshot." }
}
