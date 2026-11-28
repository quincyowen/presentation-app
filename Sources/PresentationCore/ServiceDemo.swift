import Foundation

/// A complete sample service: a song, scripture, a still, a video, and an announcement.
/// The still and the video are files the app writes. No congregation is named here.
public enum ServiceDemo {
    public static let id = "service-demo"

    public static func make(imagePath: String, videoPath: String, linesPerSlide: Int = 2) -> ServicePlan {
        var slides = SamplePlan.make(linesPerSlide: linesPerSlide).slides
        let imageID = UUID(uuidString: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1")!
        let videoID = UUID(uuidString: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb2")!
        let announcementID = UUID(uuidString: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb3")!
        let base = (slides.map(\.itemIndex).max() ?? 0) + 1
        slides.append(PlanSlide(
            id: UUID(),
            itemID: imageID,
            itemTitle: "Still",
            itemType: .media,
            sectionLabel: "Image",
            lines: ["A still image on the slide layer."],
            reference: nil,
            itemIndex: base,
            imagePath: imagePath
        ))
        slides.append(PlanSlide(
            id: UUID(),
            itemID: videoID,
            itemTitle: "Video",
            itemType: .media,
            sectionLabel: "Video",
            lines: ["A silent video on the slide layer."],
            reference: nil,
            itemIndex: base + 1,
            imagePath: videoPath
        ))
        slides.append(PlanSlide(
            id: UUID(),
            itemID: announcementID,
            itemTitle: "Welcome",
            itemType: .announcement,
            sectionLabel: "Announcement",
            lines: ["Visitors are welcome.", "Coffee is after the service."],
            reference: nil,
            itemIndex: base + 2
        ))
        return ServicePlan(
            id: id,
            organizationName: "Sample Congregation",
            title: "Sunday service",
            slides: slides
        )
    }
}

public enum PlanReflow {
    /// Rebuilds lyric and scripture slides at a new line count. Stills, video, and announcements stay as they are.
    public static func apply(_ slides: [PlanSlide], perSlide: Int) -> [PlanSlide] {
        let cap = max(1, perSlide)
        var result: [PlanSlide] = []
        var index = 0
        while index < slides.count {
            let itemID = slides[index].itemID
            var group: [PlanSlide] = []
            while index < slides.count && slides[index].itemID == itemID {
                group.append(slides[index])
                index += 1
            }
            let first = group[0]
            let keep = first.itemType == .media || first.itemType == .announcement || group.contains { $0.imagePath != nil }
            if keep {
                result.append(contentsOf: group)
                continue
            }
            let lines = group.flatMap(\.lines)
            for chunk in ChartParser.reflow(lines, perSlide: cap) {
                result.append(PlanSlide(
                    id: UUID(),
                    itemID: first.itemID,
                    itemTitle: first.itemTitle,
                    itemType: first.itemType,
                    sectionLabel: first.sectionLabel,
                    lines: chunk,
                    reference: first.reference,
                    itemIndex: first.itemIndex,
                    songID: first.songID
                ))
            }
        }
        return result
    }
}
