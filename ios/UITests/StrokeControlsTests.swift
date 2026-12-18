import XCTest

final class StrokeControlsTests: XCTestCase {
    @MainActor
    func testTodayStrokeControls() throws {
        try configureReduceMotion(enabled: false)
        try exerciseControls(fromHistory: false)
    }

    @MainActor
    func testHistoryStrokeControls() throws {
        try configureReduceMotion(enabled: false)
        try exerciseControls(fromHistory: true)
    }

    @MainActor
    func testTodayPausesInBackground() throws {
        try configureReduceMotion(enabled: false)
        try assertBackgroundPauses(fromHistory: false)
    }

    @MainActor
    func testHistoryPausesInBackground() throws {
        try configureReduceMotion(enabled: false)
        try assertBackgroundPauses(fromHistory: true)
    }

    @MainActor
    func testSwitchingTabsPausesTheOpenLesson() throws {
        try configureReduceMotion(enabled: false)
        for fromHistory in [false, true] {
            let tab = fromHistory ? "History" : "Today"
            let otherTab = fromHistory ? "Today" : "History"
            let app = launchLesson(fromHistory: fromHistory, fixedLesson: true)
            let canvas = app.descendants(matching: .any)["strokeCanvas"].firstMatch
            let complete = canvas.screenshot().pngRepresentation

            app.buttons["Replay stroke order"].tap()
            XCTAssertTrue(app.buttons["Pause"].exists)
            app.tabBars.buttons[otherTab].tap()
            XCTAssertTrue(app.tabBars.buttons[otherTab].isSelected)
            XCTAssertEqual(app.state, .runningForeground)
            app.tabBars.buttons[tab].tap()

            XCTAssertTrue(app.buttons["Play stroke order"].waitForExistence(timeout: 3), "\(tab) should return paused")
            let held = canvas.screenshot()
            XCTAssertNotEqual(held.pngRepresentation, complete)
            XCTAssertTrue(try pixels(in: held).contains(where: isRed), "\(tab) should retain the in-progress drawing")
            Thread.sleep(forTimeInterval: 1.4)
            XCTAssertEqual(canvas.screenshot().pngRepresentation, held.pngRepresentation, "\(tab) should hold until Play is tapped")
        }
    }

    @MainActor
    func testTodayDrawsFromStartToEnd() throws {
        try configureReduceMotion(enabled: false)
        try assertReplayInk(fromHistory: false, discrete: false)
    }

    @MainActor
    func testHistoryDrawsFromStartToEnd() throws {
        try configureReduceMotion(enabled: false)
        try assertReplayInk(fromHistory: true, discrete: false)
    }

    @MainActor
    func testTodayHonorsSavedAutoplayAndSpeed() throws {
        try configureReduceMotion(enabled: false)
        assertSavedAutoplay(fromHistory: false)
    }

    @MainActor
    func testHistoryHonorsSavedAutoplayAndSpeed() throws {
        try configureReduceMotion(enabled: false)
        assertSavedAutoplay(fromHistory: true)
    }

    @MainActor
    func testTodayHonorsSpeed() throws {
        try configureReduceMotion(enabled: false)
        try assertPlaybackSpeeds(fromHistory: false)
    }

    @MainActor
    func testHistoryHonorsSpeed() throws {
        try configureReduceMotion(enabled: false)
        try assertPlaybackSpeeds(fromHistory: true)
    }

    @MainActor
    func testReduceMotionSuppressesAutoplayAndReplaysInSteps() throws {
        try configureReduceMotion(enabled: true)

        for fromHistory in [false, true] {
            try assertReplayInk(fromHistory: fromHistory, discrete: true)
        }
    }

    @MainActor
    private func configureReduceMotion(enabled: Bool) throws {
        continueAfterFailure = false
        let setting = openReduceMotionSetting()
        let original = try XCTUnwrap(setting.value as? String)
        XCTAssertTrue(original == "0" || original == "1")
        let wasEnabled = original == "1"
        guard wasEnabled != enabled else { return }
        addTeardownBlock { @MainActor in
            self.setReduceMotion(self.openReduceMotionSetting(), enabled: wasEnabled)
        }
        setReduceMotion(setting, enabled: enabled)
    }

    @MainActor
    private func openReduceMotionSetting() -> XCUIElement {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        let reduceMotion = settings.switches["Reduce Motion"]
        if !reduceMotion.exists {
            let accessibility = settings.cells.containing(.staticText, identifier: "Accessibility").firstMatch
            if accessibility.exists { accessibility.tap() }
            settings.cells.containing(.staticText, identifier: "Motion").firstMatch.tap()
        }
        XCTAssertTrue(reduceMotion.waitForExistence(timeout: 5))
        return reduceMotion
    }

    @MainActor
    private func setReduceMotion(_ setting: XCUIElement, enabled: Bool) {
        let value = enabled ? "1" : "0"
        if setting.value as? String != value {
            // Settings exposes the entire row as the switch. Tap its trailing control.
            setting.coordinate(withNormalizedOffset: CGVector(dx: 0.87, dy: 0.5)).tap()
        }
        let updated = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: setting)
        XCTAssertEqual(XCTWaiter.wait(for: [updated], timeout: 5), .completed)
    }

    @MainActor
    private func launchLesson(fromHistory: Bool, speed: String? = "slow", autoplay: Bool? = false, fixedLesson: Bool = false, appearance: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        if let speed { app.launchArguments += ["-strokeSpeed", speed] }
        if let autoplay { app.launchArguments += ["-strokeAutoPlay", autoplay ? "YES" : "NO"] }
        app.launchEnvironment["UITEST_APPEARANCE"] = appearance
        if fixedLesson {
            // The starter schedule assigns 行 to April 22; History opens yesterday.
            let date = Calendar(identifier: .gregorian).date(from: DateComponents(
                year: 2026, month: 4, day: fromHistory ? 23 : 22, hour: 12
            ))!
            app.launchEnvironment["UITEST_LESSON_TIME"] = String(date.timeIntervalSince1970)
        }
        app.launch()
        if fromHistory {
            app.tabBars.buttons["History"].tap()
            let yesterday = app.cells.element(boundBy: 1)
            XCTAssertTrue(yesterday.waitForExistence(timeout: 5))
            yesterday.tap()
        }
        return app
    }

    @MainActor
    private func assertSavedAutoplay(fromHistory: Bool) {
        addTeardownBlock { @MainActor in
            self.runStrokePreferenceSetup("clear")
        }
        runStrokePreferenceSetup("seed")

        let app = launchLesson(fromHistory: fromHistory, speed: nil, autoplay: nil, fixedLesson: true)
        XCTAssertTrue(app.buttons["Pause"].exists, "Saved autoplay should start the lesson without a tap")
        // Time the end of 行 from a visible playback milestone, not from app launch or navigation.
        let secondStroke = app.staticTexts["Stroke 2 of 6"]
        let advanced = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == YES"), object: secondStroke)
        XCTAssertEqual(XCTWaiter.wait(for: [advanced], timeout: 4), .completed, "Autoplay should reach stroke 2 without tapping Play")
        let replay = app.buttons["Replay stroke order"]
        // During stroke 2, Slow has 4.8–6 seconds left; Normal has at most 4.
        XCTAssertFalse(replay.waitForExistence(timeout: 4.4), "Saved Slow should outlast Normal during autoplay")
        XCTAssertTrue(replay.waitForExistence(timeout: 3), "Autoplay should finish")
    }

    @MainActor
    private func runStrokePreferenceSetup(_ action: String) {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_STROKE_PREFERENCES"] = action
        app.launch()
        app.terminate()
    }

    @MainActor
    private func assertPlaybackSpeeds(fromHistory: Bool) throws {
        // Saved preference tests remove both keys in teardown. Omit the
        // process-local launch arguments here to exercise first launch.
        let firstLaunch = try replayDuration(fromHistory: fromHistory, speed: nil)
        let normal = try replayDuration(fromHistory: fromHistory, speed: "normal")
        let slow = try replayDuration(fromHistory: fromHistory, speed: "slow")
        let fast = try replayDuration(fromHistory: fromHistory, speed: "fast")
        XCTAssertEqual(firstLaunch, normal, accuracy: 0.15, "An unset speed should replay at Normal seconds per stroke")
        XCTAssertGreaterThan(slow, normal + 0.15, "Seconds per stroke: slow \(slow), normal \(normal)")
        XCTAssertGreaterThan(normal, fast + 0.15, "Seconds per stroke: fast \(fast), normal \(normal)")
    }

    @MainActor
    private func replayDuration(fromHistory: Bool, speed: String?) throws -> Double {
        let app = launchLesson(fromHistory: fromHistory, speed: speed, autoplay: speed == nil ? nil : false, fixedLesson: true)
        let replay = app.buttons["Replay stroke order"]
        XCTAssertTrue(replay.exists, "The lesson should open fully drawn, without autoplay")
        XCTAssertFalse(app.buttons["Pause"].exists)
        let total = try strokeCount(in: app)
        XCTAssertEqual(strokeCounter(in: app).label, "Stroke \(total) of \(total)")
        let start = ContinuousClock.now
        replay.tap()
        XCTAssertTrue(app.buttons["Pause"].exists)
        XCTAssertTrue(replay.waitForExistence(timeout: Double(total) * 1.5 + 2))
        return (ContinuousClock.now - start) / .seconds(total)
    }

    @MainActor
    private func strokeCount(in app: XCUIApplication) throws -> Int {
        let counter = strokeCounter(in: app)
        XCTAssertTrue(counter.waitForExistence(timeout: 5))
        return try XCTUnwrap(Int(counter.label.split(separator: " ").last ?? ""))
    }

    @MainActor
    private func strokeCounter(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "Stroke [0-9]+ of [0-9]+")).firstMatch
    }

    private struct ReferenceMedians: Decodable {
        let medians: [String: [[[Double]]]]
    }

    @MainActor
    private func assertReplayInk(fromHistory: Bool, discrete: Bool) throws {
        let app = launchLesson(fromHistory: fromHistory, autoplay: discrete, fixedLesson: !discrete)
        defer { app.terminate() }
        let canvas = app.descendants(matching: .any)["strokeCanvas"].firstMatch
        let replay = app.buttons["Replay stroke order"]
        XCTAssertTrue(replay.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Pause"].exists)
        if !discrete { XCTAssertEqual(canvas.label, "行") }

        // Use the raw reference, not the reveal code, to locate the first
        // stroke's entry and tip on either route.
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "strokes", withExtension: "json"))
        let reference = try JSONDecoder().decode(ReferenceMedians.self, from: Data(contentsOf: url))
        let median = try XCTUnwrap(reference.medians[canvas.label]?.first)
        let start = try XCTUnwrap(median.first), end = try XCTUnwrap(median.last)
        let rect = canvas.frame
        let screenWidth = app.frame.width
        let before = try canvasImage(in: rect, screenWidth: screenWidth)
        let background = try canvasBackground(in: before)
        XCTAssertTrue(try isInk(pixel(in: before, at: start), against: background))
        XCTAssertTrue(try isInk(pixel(in: before, at: end), against: background))

        replay.tap()
        let deadline = ContinuousClock.now + .seconds(discrete ? 3 : 5)
        var sawGuides = false
        var sawStartOnly = false
        var sawEndOnly = false
        var sawEnd = false
        var sawSecondBeforeThird = false
        var sawThirdAfterSecond = false
        while ContinuousClock.now < deadline {
            let image = try canvasImage(in: rect, screenWidth: screenWidth)
            if !discrete {
                // This point is outside every outline of 行, away from the grid.
                XCTAssertFalse(try isRed(pixel(in: image, at: [45, 700])), "Active ink must not spill outside the stroke")
            }
            if !sawEnd {
                let entry = try pixel(in: image, at: start), tip = try pixel(in: image, at: end)
                let entryIsGuide = isGuide(entry, against: background)
                let tipIsGuide = isGuide(tip, against: background)
                if entryIsGuide, tipIsGuide { sawGuides = true }
                if isRed(entry), tipIsGuide { sawStartOnly = true }
                if entryIsGuide, isRed(tip) { sawEndOnly = true }
                sawEnd = isRed(entry) && isRed(tip) || isInk(entry, against: background) && isInk(tip, against: background)
            }
            if discrete {
                if sawEnd { break }
            } else {
                // These points lie inside only the second and third outlines of 行.
                let second = try pixel(in: image, at: [324, 514])
                let third = try pixel(in: image, at: [285, 352])
                if isRed(second), isGuide(third, against: background) { sawSecondBeforeThird = true }
                if isRed(third) {
                    sawThirdAfterSecond = sawSecondBeforeThird && isInk(second, against: background)
                    break
                }
            }
        }
        XCTAssertFalse(sawEndOnly, "The tip should never paint before the entry")
        if discrete {
            XCTAssertTrue(sawGuides, "Manual Reduce Motion replay should start with faint guides")
            XCTAssertFalse(sawStartOnly, "Reduce Motion should paint a whole stroke in one step")
        } else {
            XCTAssertTrue(sawStartOnly, "The first stroke should paint its entry red while the tip is still faint")
            XCTAssertTrue(sawSecondBeforeThird, "Stroke 2 should turn red while stroke 3 is still a guide")
            XCTAssertTrue(sawThirdAfterSecond, "Stroke 3 should turn red after stroke 2 finishes")
        }
        XCTAssertTrue(sawEnd, "The first stroke should later paint its tip as well")
    }

    @MainActor
    private func assertBackgroundPauses(fromHistory: Bool) throws {
        let app = launchLesson(fromHistory: fromHistory)
        let canvas = app.descendants(matching: .any)["strokeCanvas"].firstMatch
        let total = try strokeCount(in: app)
        let replay = app.buttons["Replay stroke order"]
        let complete = canvas.screenshot().pngRepresentation
        replay.tap()
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        // Stay away longer than the entire slow demonstration.
        Thread.sleep(forTimeInterval: Double(total) * 1.2)
        app.activate()
        let resume = app.buttons["Play stroke order"]
        XCTAssertTrue(resume.waitForExistence(timeout: 3), "Returning should leave playback paused, not complete")
        let held = canvas.screenshot()
        XCTAssertNotEqual(held.pngRepresentation, complete)
        XCTAssertTrue(try pixels(in: held).contains(where: isRed), "Returning should preserve the in-progress drawing")
        let paused = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        paused.name = "\(fromHistory ? "History" : "Today") paused after returning"
        paused.lifetime = .keepAlways
        add(paused)
        resume.tap()
        XCTAssertTrue(app.buttons["Pause"].exists)
        XCTAssertTrue(replay.waitForExistence(timeout: Double(total) * 1.2 + 3))
        XCTAssertEqual(canvas.screenshot().pngRepresentation, complete)
    }

    @MainActor
    private func exerciseControls(fromHistory: Bool) throws {
        for appearance in ["light", "dark"] {
            let app = launchLesson(fromHistory: fromHistory, fixedLesson: true, appearance: appearance)
            defer { app.terminate() }
            try exerciseControls(in: app, dark: appearance == "dark")
        }
    }

    @MainActor
    private func exerciseControls(in app: XCUIApplication, dark: Bool) throws {
        let canvas = app.descendants(matching: .any)["strokeCanvas"].firstMatch
        let counter = strokeCounter(in: app)
        let previous = app.buttons["Previous stroke"]
        let next = app.buttons["Next stroke"]
        let replay = app.buttons["Replay stroke order"]
        let resume = app.buttons["Play stroke order"]

        XCTAssertTrue(replay.waitForExistence(timeout: 5))
        let total = try strokeCount(in: app)
        XCTAssertEqual(counter.label, "Stroke \(total) of \(total)")
        let completed = canvas.screenshot()
        let completeInk = completed.pngRepresentation
        let completedImage = try XCTUnwrap(completed.image.cgImage)
        let completedPixels = try pixels(in: completedImage)
        let background = try canvasBackground(in: completedImage)
        XCTAssertEqual(background < 128, dark, "The canvas must render in the requested appearance")
        XCTAssertFalse(completedPixels.contains(where: isRed))
        XCTAssertTrue(completedPixels.contains { isInk($0, against: background) }, "Completed strokes must contrast with the canvas")
        let appearance = XCTAttachment(screenshot: completed)
        appearance.name = dark ? "Completed canvas in dark mode" : "Completed canvas in light mode"
        appearance.lifetime = .keepAlways
        add(appearance)

        previous.tap()
        XCTAssertEqual(counter.label, "Stroke \(total - 1) of \(total)")
        let steppedPixels = try pixels(in: canvas.screenshot())
        XCTAssertEqual(steppedPixels.count, completedPixels.count)
        let strokePixels = zip(completedPixels, steppedPixels).filter { isInk($0.0, against: background) }.map(\.1)
        XCTAssertTrue(strokePixels.contains(where: isRed), "The active stroke should be red")
        XCTAssertTrue(strokePixels.contains { isGuide($0, against: background) }, "The final stroke should remain faint")
        if total > 2 {
            XCTAssertTrue(strokePixels.contains { isInk($0, against: background) }, "Earlier strokes should retain full ink contrast")
        }
        next.tap()
        XCTAssertEqual(counter.label, "Stroke \(total) of \(total)")
        XCTAssertEqual(canvas.screenshot().pngRepresentation, completeInk)

        try assertLiveStep(in: app, canvas: canvas, start: replay, forward: false, total: total)
        try assertLiveStep(in: app, canvas: canvas, start: resume, forward: true, total: total)
        try assertResumeKeepsPartialStroke(in: app, canvas: canvas, background: background, total: total)
    }

    @MainActor
    private func assertResumeKeepsPartialStroke(in app: XCUIApplication, canvas: XCUIElement, background: UInt8, total: Int) throws {
        let rect = canvas.frame
        let screenWidth = app.frame.width
        let resume = app.buttons["Play stroke order"]
        let counter = strokeCounter(in: app)
        // After stepping forward once, use Previous to reset to the first guide.
        app.buttons["Previous stroke"].tap()
        XCTAssertEqual(counter.label, "Stroke 0 of \(total)")
        // Play and Pause share the same location. Resolve it before playback so
        // there is no accessibility query between the sampled frame and the tap.
        let playControl = resume.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).screenPoint
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let button = origin.withOffset(CGVector(dx: playControl.x - origin.screenPoint.x, dy: playControl.y - origin.screenPoint.y))
        // Both points are inside the first outline of 行. The prefix point is
        // well past the entry so a restarted stroke cannot reach it immediately.
        let prefix: [Double] = [241, 620]
        let tip: [Double] = [156, 553]
        let began = ContinuousClock.now
        button.tap()
        var sawPartial = false
        while ContinuousClock.now < began + .milliseconds(1100) {
            let frame = try canvasImage(in: rect, screenWidth: screenWidth)
            if try isRed(pixel(in: frame, at: prefix)), try isGuide(pixel(in: frame, at: tip), against: background) {
                sawPartial = true
                button.tap()
                break
            }
        }
        XCTAssertTrue(sawPartial, "Pause must be exercised midway through the first stroke")
        XCTAssertTrue(resume.waitForExistence(timeout: 3))
        let pausedCounter = "Stroke 1 of \(total)"
        XCTAssertEqual(counter.label, pausedCounter)
        let paused = canvas.screenshot()
        let pausedFrame = try XCTUnwrap(paused.image.cgImage)
        XCTAssertTrue(try isRed(pixel(in: pausedFrame, at: prefix)), "Pause must hold a painted prefix")
        XCTAssertTrue(try isGuide(pixel(in: pausedFrame, at: tip), against: background), "Pause must leave the tip unpainted")
        let advances = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", pausedCounter), object: counter)
        XCTAssertEqual(XCTWaiter.wait(for: [advances], timeout: 1.4), .timedOut)
        XCTAssertEqual(canvas.screenshot().pngRepresentation, paused.pngRepresentation)

        button.tap()
        let deadline = ContinuousClock.now + .seconds(2)
        while ContinuousClock.now < deadline {
            let frame = try canvasImage(in: rect, screenWidth: screenWidth)
            let prefixInk = try pixel(in: frame, at: prefix)
            XCTAssertTrue(isRed(prefixInk) || isInk(prefixInk, against: background), "Resume must preserve the already painted prefix")
            let tipInk = try pixel(in: frame, at: tip)
            if isRed(tipInk) || isInk(tipInk, against: background) { return }
        }
        XCTFail("Resume must extend the painted prefix to the tip")
    }

    @MainActor
    private func assertLiveStep(in app: XCUIApplication, canvas: XCUIElement, start: XCUIElement, forward: Bool, total: Int) throws {
        let button = app.buttons[forward ? "Next stroke" : "Previous stroke"]
        let rect = canvas.frame
        let screenWidth = app.frame.width
        let background = try canvasBackground(in: canvasImage(in: rect, screenWidth: screenWidth))
        // These points are inside the first outline of 行, near its entry and tip.
        let entry: [Double] = [334, 817]
        let tip: [Double] = [156, 553]
        let began = ContinuousClock.now
        start.tap()
        var sawPartialStroke = false
        while ContinuousClock.now < began + .milliseconds(950) {
            let frame = try canvasImage(in: rect, screenWidth: screenWidth)
            if try isRed(pixel(in: frame, at: entry)), try isGuide(pixel(in: frame, at: tip), against: background) {
                sawPartialStroke = true
                break
            }
        }
        XCTAssertTrue(sawPartialStroke, "\(button) must be exercised with the first stroke partially painted")
        button.tap()

        // At Slow, the first stroke cannot finish in less than 1.2 seconds.
        // Time both taps to make sure it did not finish between the frame and the step.
        XCTAssertLessThan(ContinuousClock.now - began, .milliseconds(1200), "The step must land within the first stroke")
        XCTAssertTrue(app.buttons["Play stroke order"].exists, "\(button) must pause live playback without a separate Pause tap")
        XCTAssertEqual(strokeCounter(in: app).label, "Stroke \(forward ? 1 : 0) of \(total)")
        let held = canvas.screenshot()
        let boundary = try XCTUnwrap(held.image.cgImage)
        for point in [entry, tip] {
            let ink = try pixel(in: boundary, at: point)
            XCTAssertTrue(forward ? isRed(ink) : isGuide(ink, against: background), "Stepping should snap to a whole stroke or its guide")
        }
        Thread.sleep(forTimeInterval: 1.3)
        XCTAssertEqual(canvas.screenshot().pngRepresentation, held.pngRepresentation, "The drawing should hold at the step boundary")
    }

    private typealias Pixel = (red: UInt8, green: UInt8, blue: UInt8)

    private func pixels(in screenshot: XCUIScreenshot) throws -> [Pixel] {
        try pixels(in: XCTUnwrap(screenshot.image.cgImage))
    }

    private func canvasImage(in rect: CGRect, screenWidth: CGFloat) throws -> CGImage {
        let screen = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
        let scale = CGFloat(screen.width) / screenWidth
        return try XCTUnwrap(screen.cropping(to: rect.applying(CGAffineTransform(scaleX: scale, y: scale)).integral))
    }

    private func pixel(in image: CGImage, at point: [Double]) throws -> Pixel {
        let x = Int(point[0] * Double(image.width) / 1024)
        let y = Int((900 - point[1]) * Double(image.height) / 1024)
        let sample = try XCTUnwrap(image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)))
        return try XCTUnwrap(pixels(in: sample).first)
    }

    private func canvasBackground(in image: CGImage) throws -> UInt8 {
        // Sample the unpainted margin, away from grid lines and the border.
        try pixel(in: image, at: [30, 850]).red
    }

    private func pixels(in image: CGImage) throws -> [Pixel] {
        let colorSpace = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try XCTUnwrap(CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        let bytes = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        return stride(from: 0, to: image.width * image.height * 4, by: 4).map { (bytes[$0], bytes[$0 + 1], bytes[$0 + 2]) }
    }

    private func isRed(_ pixel: Pixel) -> Bool {
        pixel.red > 170 && pixel.green < 85 && pixel.blue < 70
    }

    private func isInk(_ pixel: Pixel, against background: UInt8) -> Bool {
        abs(Int(pixel.red) - Int(background)) > 175 && !isRed(pixel)
    }

    private func isGuide(_ pixel: Pixel, against background: UInt8) -> Bool {
        (7 ... 85).contains(abs(Int(pixel.red) - Int(background))) && abs(Int(pixel.red) - Int(pixel.blue)) < 12
    }
}
