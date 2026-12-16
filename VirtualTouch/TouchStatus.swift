import Foundation

/// Everything the app looks at when it decides whether touch is, or can be, on.
struct TouchConditions: Equatable {
    var wantsTouch = false          // the switch: what the user asked for
    var isRunning = false           // what is actually happening
    var hasAccess = true
    var touchUpIsRunning = false
    var hasPanelChoice = false      // a touchscreen has been chosen; it may be unplugged right now
    var panelIsConnected = false
    var hasDisplayChoice = false
    var displayIsConnected = false
    var failure: String?            // the last attempt to start failed with this
}

/// What the app shows, and what it does next, for a set of conditions.
enum TouchStatus: Equatable {
    case off
    case on
    case ready                      // nothing is missing; touch is about to come on
    case needsAccess
    case touchUpIsRunning
    case noTouchscreen              // none chosen and none to choose from
    case waitingForTouchscreen
    case waitingForDisplay
    case failed(String)

    init(_ conditions: TouchConditions) {
        if conditions.isRunning { self = .on }
        else if !conditions.wantsTouch { self = .off }
        else if !conditions.hasAccess { self = .needsAccess }
        else if conditions.touchUpIsRunning { self = .touchUpIsRunning }
        else if !conditions.hasPanelChoice { self = .noTouchscreen }
        else if !conditions.panelIsConnected { self = .waitingForTouchscreen }
        else if !conditions.hasDisplayChoice || !conditions.displayIsConnected { self = .waitingForDisplay }
        else if let failure = conditions.failure { self = .failed(failure) }
        else { self = .ready }
    }
}

/// The three pictures the menu bar icon can show.
enum MenuBarState: Equatable {
    case off, on, attention
}

/// The decisions that start touch without the user asking, kept free of side effects so the
/// self-test can check them.
enum TouchDecision {
    /// A touchscreen and its display have to stay in place this long before touch comes on by
    /// itself, so a monitor that is still waking up is left alone.
    static let settleTime: TimeInterval = 3

    /// Touch comes on at launch only when the user asked for that, and never straight after a
    /// session that did not end cleanly: if starting is what ended it, starting again at every
    /// login would lock the user out.
    static func wantsTouchAtLaunch(turnsOnAutomatically: Bool, lastSessionEndedUnexpectedly: Bool) -> Bool {
        turnsOnAutomatically && !lastSessionEndedUnexpectedly
    }

    /// Plugging the touchscreen in switches touch back on under the same rule.
    static func switchesOnWhenTouchscreenArrives(turnsOnAutomatically: Bool, heldBack: Bool) -> Bool {
        turnsOnAutomatically && !heldBack
    }

    /// A start the user asked for happens at once; one the app makes by itself waits for the
    /// settle time. Nothing starts in any state other than `ready`, so a failed attempt is not
    /// repeated until something changes.
    static func startsNow(_ status: TouchStatus, readyFor: TimeInterval, userAsked: Bool) -> Bool {
        status == .ready && (userAsked || readyFor >= settleTime)
    }

    static func menuBarState(_ status: TouchStatus, hasAccess: Bool, heldBack: Bool) -> MenuBarState {
        switch status {
        case .on: return .on
        case .ready: return .off
        case .off: return (heldBack || !hasAccess) ? .attention : .off
        default: return .attention
        }
    }

    /// Run by `--selftest`.
    static func selfTest() -> Bool {
        var ready = TouchConditions()
        ready.wantsTouch = true
        ready.hasPanelChoice = true; ready.panelIsConnected = true
        ready.hasDisplayChoice = true; ready.displayIsConnected = true

        func status(_ change: (inout TouchConditions) -> Void) -> TouchStatus {
            var conditions = ready
            change(&conditions)
            return TouchStatus(conditions)
        }
        let checks: [(String, Bool)] = [
            ("ready when nothing is missing", status { _ in } == .ready),
            ("off when not asked for", status { $0.wantsTouch = false } == .off),
            ("on while running", status { $0.isRunning = true } == .on),
            ("permission comes first", status { $0.hasAccess = false; $0.panelIsConnected = false } == .needsAccess),
            ("Touch Up blocks", status { $0.touchUpIsRunning = true } == .touchUpIsRunning),
            ("nothing chosen", status { $0.hasPanelChoice = false; $0.panelIsConnected = false } == .noTouchscreen),
            ("waits for the touchscreen", status { $0.panelIsConnected = false } == .waitingForTouchscreen),
            ("waits for the display", status { $0.displayIsConnected = false } == .waitingForDisplay),
            ("a failure sticks", status { $0.failure = "no" } == .failed("no")),
            ("an unplugged touchscreen hides an old failure",
             status { $0.failure = "no"; $0.panelIsConnected = false } == .waitingForTouchscreen),

            ("starts at once when asked", startsNow(.ready, readyFor: 0, userAsked: true)),
            ("waits before starting by itself", !startsNow(.ready, readyFor: settleTime - 0.1, userAsked: false)),
            ("starts by itself once settled", startsNow(.ready, readyFor: settleTime, userAsked: false)),
            ("never starts while waiting", !startsNow(.waitingForTouchscreen, readyFor: 60, userAsked: true)),
            ("never repeats a failed start", !startsNow(.failed("no"), readyFor: 60, userAsked: false)),
            ("never starts when off", !startsNow(.off, readyFor: 60, userAsked: false)),

            ("on at launch when asked for", wantsTouchAtLaunch(turnsOnAutomatically: true, lastSessionEndedUnexpectedly: false)),
            ("off at launch by default", !wantsTouchAtLaunch(turnsOnAutomatically: false, lastSessionEndedUnexpectedly: false)),
            ("held back after an unexpected end", !wantsTouchAtLaunch(turnsOnAutomatically: true, lastSessionEndedUnexpectedly: true)),
            ("plugging in switches on", switchesOnWhenTouchscreenArrives(turnsOnAutomatically: true, heldBack: false)),
            ("plugging in does nothing while held back", !switchesOnWhenTouchscreenArrives(turnsOnAutomatically: true, heldBack: true)),
            ("plugging in does nothing unless asked for", !switchesOnWhenTouchscreenArrives(turnsOnAutomatically: false, heldBack: false)),

            ("icon: on", menuBarState(.on, hasAccess: true, heldBack: false) == .on),
            ("icon: off", menuBarState(.off, hasAccess: true, heldBack: false) == .off),
            ("icon: missing permission shows even when off", menuBarState(.off, hasAccess: false, heldBack: false) == .attention),
            ("icon: held back shows", menuBarState(.off, hasAccess: true, heldBack: true) == .attention),
            ("icon: waiting shows", menuBarState(.waitingForTouchscreen, hasAccess: true, heldBack: false) == .attention),
        ]
        let failed = checks.filter { !$0.1 }.map(\.0)
        print(failed.isEmpty ? "start decisions: \(checks.count) checks ok"
                             : "start decisions WRONG: \(failed.joined(separator: "; "))")
        return failed.isEmpty
    }
}

/// A file that exists while touch is on, written before the virtual touchscreen is created and
/// removed when it is taken away again. Finding it at launch means the last session did not end
/// cleanly. It is a file, not a preference, because a preference is written in the background
/// and can be lost when the whole login session goes down a moment later.
struct SessionMarker {
    let url: URL?

    init(folder: URL?) {
        url = folder?.appendingPathComponent("touch-is-on")
    }

    /// The marker of the app itself, in its Application Support folder.
    static let live = SessionMarker(folder: (try? FileManager.default.url(
        for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false))?
        .appendingPathComponent(Bundle.main.bundleIdentifier ?? "VirtualTouch", isDirectory: true))

    var exists: Bool {
        guard let url else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }

    /// Returns false when the marker could not be put on disk.
    @discardableResult func write() -> Bool {
        guard let url else { return false }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            guard FileManager.default.createFile(atPath: url.path, contents: Data("\(Date())\n".utf8)) else { return false }
            let handle = try FileHandle(forWritingTo: url)
            try handle.synchronize()        // on disk before the risky part begins
            try handle.close()
            return true
        } catch {
            return false
        }
    }

    func clear() {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }

    /// Run by `--selftest`, in a folder of its own: the app's real marker may belong to a copy
    /// that is running right now.
    static func selfTest() -> Bool {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("VirtualTouch-selftest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let marker = SessionMarker(folder: folder)
        let checks: [(String, Bool)] = [
            ("absent at first", !marker.exists),
            ("written into a folder that is not there yet", marker.write()),
            ("found after writing", marker.exists),
            ("written over itself", marker.write() && marker.exists),
            ("gone after clearing", { marker.clear(); return !marker.exists }()),
            ("clearing twice is harmless", { marker.clear(); return !marker.exists }()),
            ("no folder means no marker", !SessionMarker(folder: nil).write() && !SessionMarker(folder: nil).exists),
        ]
        let failed = checks.filter { !$0.1 }.map(\.0)
        print(failed.isEmpty ? "session marker: \(checks.count) checks ok"
                             : "session marker WRONG: \(failed.joined(separator: "; "))")
        return failed.isEmpty
    }
}
