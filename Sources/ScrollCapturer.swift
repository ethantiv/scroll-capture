import AppKit
import OSLog
import ScreenCaptureKit

enum CaptureError: LocalizedError {
    case noWindow, captureFailed, misaligned, notScrolled

    var errorDescription: String? {
        switch self {
        case .noWindow: "Brak okna pod kursorem."
        case .captureFailed: "Nie udało się zrobić zrzutu okna."
        case .misaligned: "Nie udało się dopasować kolejnych zrzutów (animacja lub zmienna treść?)."
        case .notScrolled: "Okno się nie przewinęło (strona już na dole albo kursor poza obszarem przewijania?)."
        }
    }
}

@MainActor
struct ScrollCapturer {
    var maxHeight = 20_000
    var settleDelay: Duration = .milliseconds(350)
    var retries = 3

    func capture(region: CGRect? = nil) async throws -> CGImage {
        try await Self.waitForModifierRelease()
        guard let point = region.map({ CGPoint(x: $0.midX, y: $0.midY) }) ?? CGEvent(source: nil)?.location else { throw CaptureError.noWindow }
        let (filter, config, bounds) = try await Self.windowFilter(at: point)
        let scale = CGFloat(filter.pointPixelScale)
        let hit = Self.scrollArea(at: point)?.intersection(bounds) ?? .null
        let area = hit.isEmpty ? bounds : hit
        let picked = region?.intersection(area) ?? .null
        let shot = picked.isEmpty ? area : picked
        let step = Int32(shot.height / 3)
        let expected = Int(CGFloat(step) * scale)
        let parking = Self.parkingSpot(outside: bounds)
        func pixels(_ rect: CGRect) -> CGRect {
            CGRect(x: (rect.minX - bounds.minX) * scale, y: (rect.minY - bounds.minY) * scale,
                   width: rect.width * scale, height: rect.height * scale).integral
        }
        var crop = pixels(area)
        Self.log.info("start: window \(bounds.debugDescription, privacy: .public) scroll area \(area.debugDescription, privacy: .public) region \(shot.debugDescription, privacy: .public) scale \(scale) step \(step) pt, AX trusted \(AXIsProcessTrusted())")
        Self.moveCursor(to: parking)
        defer { Self.moveCursor(to: point) }
        try await Task.sleep(for: settleDelay)

        let firstImage = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        let trim = min(max(Frame(firstImage).cornerRadius, Int(16 * scale)), Int(32 * scale))
        crop = crop.insetBy(dx: CGFloat(trim), dy: 0).intersection(pixels(shot))
        func cropped(_ image: CGImage) throws -> Frame {
            guard let part = image.cropping(to: crop) else { throw CaptureError.captureFailed }
            return Frame(part)
        }
        let first = try cropped(firstImage)
        var stitcher = Stitcher(first: first)
        var previous = firstImage
        var stillSteps = 0
        while stitcher.height < maxHeight {
            do {
                try Task.checkCancellation()
                Self.moveCursor(to: point)
                try await Task.sleep(for: .milliseconds(80))
                try await Self.scroll(by: step, at: point)
                Self.moveCursor(to: parking)
                var shift: Int?
                var next = previous
                for attempt in 0...retries {
                    try await Task.sleep(for: settleDelay)
                    next = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
                    shift = stitcher.append(try cropped(next), expectedShift: expected)
                    let match = stitcher.lastMatch
                    Self.log.info("attempt \(attempt): shift \(shift ?? -1) px of expected \(expected), best \(match.best, format: .fixed(precision: 2)), changed \(match.changed, format: .fixed(precision: 2)), height \(stitcher.height)")
                    if shift != nil { break }
                }
                guard let shift else {
                    Self.saveForDebugging(previous: previous, failed: next)
                    if stitcher.height > first.height { break }
                    throw CaptureError.misaligned
                }
                previous = next
                stillSteps = shift == 0 ? stillSteps + 1 : 0
                if stillSteps == 2 { break }
            } catch {
                Self.log.info("stopped at \(stitcher.height) px: \(error.localizedDescription, privacy: .public)")
                if stitcher.height == first.height { throw error }
                break
            }
        }
        Self.log.info("done: \(stitcher.height) px")
        if stillSteps == 2 && stitcher.height == first.height { throw CaptureError.notScrolled }
        guard let result = stitcher.image().cgImage(colorSpace: firstImage.colorSpace) else { throw CaptureError.captureFailed }
        return result
    }

    private static let log = Logger(subsystem: "com.mirek.scrollcapture", category: "capture")

    private static func saveForDebugging(previous: CGImage, failed: CGImage) {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appending(path: "com.mirek.scrollcapture")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (name, image) in [("previous", previous), ("failed", failed)] {
            try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: folder.appending(path: "\(name).png"))
        }
        log.error("no matching shift; frames saved to \(folder.path, privacy: .public)")
    }

    private static func waitForModifierRelease() async throws {
        let modifiers: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand, .maskShift]
        let deadline = ContinuousClock.now + .seconds(2)
        while !CGEventSource.flagsState(.hidSystemState).isDisjoint(with: modifiers), ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    private static func scrollArea(at point: CGPoint) -> CGRect? {
        var hit: AXUIElement?
        guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(point.x), Float(point.y), &hit) == .success else { return nil }
        func value(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
            var result: CFTypeRef?
            return AXUIElementCopyAttributeValue(element, name as CFString, &result) == .success ? result : nil
        }
        var element = hit
        while let current = element {
            if value(current, kAXRoleAttribute) as? String == kAXScrollAreaRole,
               let position = value(current, kAXPositionAttribute), let size = value(current, kAXSizeAttribute) {
                var origin = CGPoint.zero, extent = CGSize.zero
                AXValueGetValue(position as! AXValue, .cgPoint, &origin)
                AXValueGetValue(size as! AXValue, .cgSize, &extent)
                return CGRect(origin: origin, size: extent)
            }
            element = value(current, kAXParentAttribute).map { $0 as! AXUIElement }
        }
        return nil
    }

    private static func moveCursor(to point: CGPoint) {
        CGEvent(mouseEventSource: CGEventSource(stateID: .privateState), mouseType: .mouseMoved,
                mouseCursorPosition: point, mouseButton: .left)?.post(tap: .cghidEventTap)
    }

    private static func parkingSpot(outside window: CGRect) -> CGPoint {
        let display = CGDisplayBounds(CGMainDisplayID())
        let right = CGPoint(x: display.maxX - 2, y: display.minY + 100)
        let left = CGPoint(x: display.minX + 1, y: display.minY + 100)
        return window.contains(right) && !window.contains(left) ? left : right
    }

    private static func windowFilter(at point: CGPoint) async throws -> (SCContentFilter, SCStreamConfiguration, CGRect) {
        let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let hit = info.first { window in
            guard window[kCGWindowLayer as String] as? Int == 0,
                  window[kCGWindowOwnerPID as String] as? Int32 != ownPID,
                  let dict = window[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: dict) else { return false }
            return bounds.contains(point)
        }
        guard let id = hit?[kCGWindowNumber as String] as? CGWindowID,
              let dict = hit?[kCGWindowBounds as String] as? NSDictionary,
              let bounds = CGRect(dictionaryRepresentation: dict) else { throw CaptureError.noWindow }
        let content = try await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: true)
        guard let window = content.windows.first(where: { $0.windowID == id }) else { throw CaptureError.noWindow }

        let filter = SCContentFilter(desktopIndependentWindow: window)
        let config = SCStreamConfiguration()
        config.width = Int(filter.contentRect.width * CGFloat(filter.pointPixelScale))
        config.height = Int(filter.contentRect.height * CGFloat(filter.pointPixelScale))
        config.showsCursor = false
        config.ignoreShadowsSingleWindow = true
        return (filter, config, bounds)
    }

    private static func scroll(by points: Int32, at point: CGPoint) async throws {
        let source = CGEventSource(stateID: .privateState)
        var left = points
        while left > 0 {
            let delta = min(20, left)
            let event = CGEvent(scrollWheelEvent2Source: source, units: .pixel, wheelCount: 1, wheel1: -delta, wheel2: 0, wheel3: 0)
            event?.location = point
            event?.flags = []
            event?.post(tap: .cghidEventTap)
            left -= delta
            try await Task.sleep(for: .milliseconds(8))
        }
    }
}
