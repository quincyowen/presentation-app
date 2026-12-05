import Foundation

/// Where the audience window is allowed to go.
/// `PRESENTATION_KEEP_DISPLAYS=1` keeps the output windowed and never takes a physical display.
public enum AudiencePlacement: Equatable {
    case windowed
    case display(String)

    public static func resolve(requestedDisplayID: String?, keepDisplays: Bool) -> AudiencePlacement {
        let trimmed = requestedDisplayID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if keepDisplays || trimmed.isEmpty { return .windowed }
        return .display(trimmed)
    }

    public static func keepDisplays(environment: [String: String] = ProcessInfo.processInfo.environment) -> Bool {
        environment["PRESENTATION_KEEP_DISPLAYS"] == "1"
    }
}

/// Operator transport that the booth and the tests share: advance, back, and the clear buttons.
public struct OperatorSession: Equatable {
    public var plan: ServicePlan
    public var liveIndex: Int
    public var cleared: Set<LayerKind>
    public var showingLogo: Bool

    public init(plan: ServicePlan, liveIndex: Int = 0, cleared: Set<LayerKind> = [], showingLogo: Bool = false) {
        self.plan = plan
        if plan.slides.isEmpty {
            self.liveIndex = 0
        } else {
            self.liveIndex = min(max(0, liveIndex), plan.slides.count - 1)
        }
        self.cleared = cleared
        self.showingLogo = showingLogo
    }

    public var liveSlide: PlanSlide? {
        plan.slides.indices.contains(liveIndex) ? plan.slides[liveIndex] : nil
    }

    /// The slide that would go live on the next advance. Nil at the end of the service.
    public var nextSlide: PlanSlide? {
        let next = liveIndex + 1
        guard plan.slides.indices.contains(next) else { return nil }
        return plan.slides[next]
    }

    public var previewIndex: Int {
        guard !plan.slides.isEmpty else { return 0 }
        let next = liveIndex + 1
        if plan.slides.indices.contains(next) { return next }
        return liveIndex
    }

    public mutating func advance() {
        guard !plan.slides.isEmpty else { return }
        if liveIndex < plan.slides.count - 1 { liveIndex += 1 }
        reveal()
    }

    public mutating func back() {
        guard !plan.slides.isEmpty else { return }
        liveIndex = max(0, liveIndex - 1)
        reveal()
    }

    public mutating func go(to index: Int) {
        guard plan.slides.indices.contains(index) else { return }
        liveIndex = index
        reveal()
    }

    /// Clear the words on the slide and the lower third. The background stays.
    public mutating func clearWords() {
        cleared.insert(.slide)
        cleared.insert(.lowerThird)
    }

    public mutating func clearBackground() {
        cleared.insert(.background)
    }

    /// Replace the words with the logo and keep the background.
    public mutating func showLogo() {
        cleared.insert(.slide)
        cleared.insert(.lowerThird)
        cleared.insert(.announcements)
        cleared.insert(.messages)
        cleared.remove(.overlay)
        cleared.remove(.background)
        cleared.remove(.screenColor)
        showingLogo = true
    }

    /// Take the logo down and bring the words back.
    public mutating func hideLogo() {
        showingLogo = false
        cleared.remove(.slide)
        cleared.remove(.lowerThird)
        cleared.remove(.announcements)
        cleared.remove(.messages)
    }

    /// One key shows the logo, and the same key hides it.
    public mutating func toggleLogo() {
        if showingLogo { hideLogo() } else { showLogo() }
    }

    public mutating func clearAll() {
        cleared = Set(LayerKind.allCases)
        showingLogo = false
    }

    private mutating func reveal() {
        let wasLogo = showingLogo
        showingLogo = false
        cleared.remove(.slide)
        cleared.remove(.lowerThird)
        cleared.remove(.background)
        cleared.remove(.screenColor)
        if wasLogo { cleared.insert(.overlay) }
    }
}
