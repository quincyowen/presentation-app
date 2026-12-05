import Foundation

/// What the stage screen shows. The window and the NDI Stage output both use this.
public struct StageBoard: Equatable {
    public var current: [String]
    public var upcoming: [String]
    public var clock: String
    public var timer: String
    public var overrun: Bool
    public var message: String

    public init(current: [String], upcoming: [String], clock: String, timer: String, overrun: Bool, message: String) {
        self.current = current
        self.upcoming = upcoming
        self.clock = clock
        self.timer = timer
        self.overrun = overrun
        self.message = message
    }
}

public enum StageBoardBuilder {
    public static func make(slides: [PlanSlide], liveIndex: Int, previewIndex: Int, clock: String, timer: String, overrun: Bool, message: String) -> StageBoard {
        StageBoard(
            current: slides.indices.contains(liveIndex) ? slides[liveIndex].lines : [],
            upcoming: slides.indices.contains(previewIndex) ? slides[previewIndex].lines : [],
            clock: clock,
            timer: timer,
            overrun: overrun,
            message: message
        )
    }
}

public enum StagePlacement {
    public static let ndiName = "Stage"

    public static func origin(keepDisplays: Bool, screenX: Double, screenY: Double) -> (x: Double, y: Double) {
        keepDisplays ? (-20000, -20000) : (screenX + 40, screenY + 40)
    }

    public static func ordersOnScreen(keepDisplays: Bool) -> Bool { !keepDisplays }
}
