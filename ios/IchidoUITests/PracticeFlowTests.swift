import XCTest

final class PracticeFlowTests: XCTestCase {
  @MainActor
  func testEveryScreenOpensFullSizeAndBackReturns() {
    let app = launch()
    let suffix = UUID().uuidString.prefix(6).lowercased()
    let first = "Please review the notes " + suffix
    let second = "Let us meet on Friday " + suffix
    write(first, in: app)
    assertActive(first, in: app)
    goBack(to: "Library", in: app)
    write(second, in: app)
    assertActive(second, in: app)

    app.buttons["allTakes"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["No Takes yet."].waitForExistence(timeout: 5))
    goBack(to: "Practice", in: app)
    assertActive(second, in: app)
    goBack(to: "Library", in: app)

    reveal(savedPractice(first, in: app), in: app)
    savedPractice(first, in: app).tap()
    assertActive(first, in: app)
    XCTAssertFalse(app.sheets.firstMatch.exists)

    // Continue returns to the last opened Practice after a relaunch.
    app.terminate()
    app.launch()
    app.buttons["continuePractice"].firstMatch.tap()
    assertActive(first, in: app)
    goBack(to: "Library", in: app)

    tab("Profile", in: app).tap()
    app.buttons["Settings"].firstMatch.tap()
    XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    XCTAssertFalse(app.sheets.firstMatch.exists)
    goBack(to: "Profile", in: app)
  }

  @MainActor
  func testWelcomeShowsOnlyOnFirstLaunch() {
    let app = XCUIApplication()
    app.launchArguments = ["-welcomeSeen", "NO"]
    app.launch()
    XCTAssertTrue(app.staticTexts["Welcome to Ichido"].waitForExistence(timeout: 5))
    app.terminate()
    app.launchArguments = ["-welcomeSeen", "YES"]
    app.launch()
    XCTAssertTrue(tab("Library", in: app).waitForExistence(timeout: 5))
    XCTAssertFalse(app.staticTexts["Welcome to Ichido"].exists)
  }

  @MainActor
  func testSampleCancelConfirmReplayAndDelete() {
    let app = launch()
    let sampleTitle = "The review can move to Friday."
    let saved = savedPractice(sampleTitle, in: app)
    // A previous installation may have a sample below the visible List cells.
    if !saved.exists && !app.staticTexts["No Practices yet"].exists {
      for _ in 0..<4 where !saved.exists { app.swipeUp() }
    }
    if saved.exists { deletePractice(saved, in: app) }
    chooseStart("Try the sample", in: app)
    let confirm = app.buttons["confirmClip"].firstMatch
    XCTAssertTrue(confirm.waitForExistence(timeout: 20), "Run sample test on a fresh install.")
    XCTAssertTrue(app.staticTexts["samplePresetRange"].waitForExistence(timeout: 8))
    attach("Sample preview", app: app)
    goBack(to: "New Practice", in: app)

    chooseStart("Try the sample", in: app)
    XCTAssertTrue(
      confirm.waitForExistence(timeout: 20), "Going back must not create a sample Practice.")
    let ready = XCTNSPredicateExpectation(
      predicate: NSPredicate(format: "enabled == true"), object: confirm)
    XCTAssertEqual(
      XCTWaiter.wait(for: [ready], timeout: 20), .completed, "The sample needs to finish preparing."
    )
    reveal(confirm, in: app)
    confirm.tap()
    assertActive(sampleTitle, in: app)
    let reference = app.buttons["Play reference"].firstMatch
    reveal(reference, in: app)
    XCTAssertTrue(reference.isHittable)
    attach("Sample practice with reference", app: app)
    reference.tap()
    let pause = app.buttons["Pause reference"].firstMatch
    pause.tap()
    let resume = app.buttons["Resume reference"].firstMatch
    XCTAssertTrue(resume.waitForExistence(timeout: 2))
    attach("Reference paused", app: app)
    resume.tap()
    XCTAssertTrue(reference.waitForExistence(timeout: 5))

    goBack(to: "Library", in: app)
    chooseStart("Try the sample", in: app)
    assertActive(sampleTitle, in: app)
    goBack(to: "Library", in: app)
    // Library retains its scroll position when the sample is recreated at the top.
    let recreated = savedPractice(sampleTitle, in: app)
    reveal(recreated, in: app, startingAtTop: true)
    XCTAssertEqual(savedPracticeRows(sampleTitle, in: app).count, 1)
    deletePractice(recreated, in: app)
    XCTAssertTrue(recreated.waitForNonExistence(timeout: 5))

    chooseStart("Try the sample", in: app)
    XCTAssertTrue(confirm.waitForExistence(timeout: 20), "Deleting the sample restores its picker.")
    goBack(to: "New Practice", in: app)
  }

  @MainActor
  func testDeniedMicrophoneDoesNotCreateTake() {
    let app = launch()
    let line = "Can we start here?"
    write(line, in: app)
    let record = app.buttons["recordTake"].firstMatch
    XCTAssertTrue(record.waitForExistence(timeout: 5))
    record.tap()
    let alert = app.alerts["Microphone access is off"]
    XCTAssertTrue(
      alert.waitForExistence(timeout: 8), "Pre-deny the microphone on the disposable simulator before running.")
    attach("Microphone denied", app: app)
    alert.buttons["Not now"].tap()
    assertActive(line, in: app)
    let history = app.buttons["allTakes"].firstMatch
    reveal(history, in: app)
    history.tap()
    XCTAssertTrue(app.staticTexts["No Takes yet."].waitForExistence(timeout: 5))
  }

  @MainActor
  func testRecallKeepsWordsHiddenWhileViewingTakeHistory() {
    let app = launch()
    let line = "Recall the meeting notes " + UUID().uuidString.prefix(6).lowercased()
    write(line, in: app)
    assertActive(line, in: app)
    let hide = app.buttons["Hide words"].firstMatch
    reveal(hide, in: app)
    hide.tap()
    XCTAssertFalse(app.staticTexts[line].exists)
    let history = app.buttons["allTakes"].firstMatch
    reveal(history, in: app)
    history.tap()
    XCTAssertTrue(app.staticTexts["Line hidden for recall"].waitForExistence(timeout: 5))
    XCTAssertFalse(app.staticTexts[line].exists)
    goBack(to: "Practice", in: app)
    XCTAssertFalse(app.staticTexts[line].exists)
    // Library must not disclose the hidden line in its visible or spoken labels.
    goBack(to: "Library", in: app)
    let hiddenRow = savedPractice("Line hidden for recall", in: app)
    XCTAssertTrue(hiddenRow.waitForExistence(timeout: 5))
    XCTAssertFalse(savedPractice(line, in: app).exists)
    XCTAssertFalse(app.staticTexts[line].exists)
    attach("Recall in Library", app: app)
    hiddenRow.tap()
    let show = app.buttons["Show words"].firstMatch
    XCTAssertTrue(show.waitForExistence(timeout: 5))
    XCTAssertFalse(app.staticTexts[line].exists)
    show.tap()
    assertActive(line, in: app)
  }

  @MainActor
  func testOverLimitDraftCanBeShortenedWithoutRetyping() {
    let app = launch()
    chooseStart("Write a line", in: app)
    let field = app.descendants(matching: .any).matching(
      NSPredicate(format: "placeholderValue == %@", "A line you want to say")
    ).firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    field.tap()
    let valid = Array(repeating: "go", count: 30).joined(separator: " ")
    field.typeText(valid + " x")
    let save = app.buttons["Use line"].firstMatch
    XCTAssertFalse(save.isEnabled)
    XCTAssertTrue(app.staticTexts["wordLimitWarning"].waitForExistence(timeout: 3))
    app.typeText(XCUIKeyboardKey.delete.rawValue)
    XCTAssertTrue(save.isEnabled)
    XCTAssertFalse(app.staticTexts["wordLimitWarning"].exists)
    save.tap()
    assertActive(valid, in: app)
  }

  /// The welcome screen has its own test; skip it everywhere else.
  @MainActor
  private func launch() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-welcomeSeen", "YES"]
    app.launch()
    return app
  }

  @MainActor
  private func goBack(to title: String, in app: XCUIApplication) {
    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5))
  }

  @MainActor
  private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
    app.tabBars.buttons[name].firstMatch
  }

  @MainActor
  private func savedPractice(_ title: String, in app: XCUIApplication) -> XCUIElement {
    savedPracticeRows(title, in: app).firstMatch
  }

  @MainActor
  private func savedPracticeRows(_ title: String, in app: XCUIApplication) -> XCUIElementQuery {
    app.buttons.matching(NSPredicate(
      format: "identifier BEGINSWITH %@ AND label BEGINSWITH %@", "preview-", title + ", "))
  }

  @MainActor
  private func write(_ line: String, in app: XCUIApplication) {
    chooseStart("Write a line", in: app)
    let field = app.descendants(matching: .any).matching(
      NSPredicate(format: "placeholderValue == %@", "A line you want to say")
    ).firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    field.tap()
    field.typeText(line)
    app.buttons["Use line"].tap()
  }

  @MainActor
  private func chooseStart(_ label: String, in app: XCUIApplication) {
    if tab("New", in: app).isHittable { tab("New", in: app).tap() }
    let direct = app.buttons[label].firstMatch
    XCTAssertTrue(direct.waitForExistence(timeout: 5))
    direct.tap()
  }

  @MainActor
  private func deletePractice(_ row: XCUIElement, in app: XCUIApplication) {
    reveal(row, in: app)
    row.swipeLeft()
    app.buttons["Delete"].firstMatch.tap()
    XCTAssertTrue(app.buttons["Delete Practice"].waitForExistence(timeout: 5))
    app.buttons["Delete Practice"].tap()
  }

  @MainActor
  private func assertActive(_ title: String, in app: XCUIApplication) {
    let active = app.staticTexts["activeLine"].firstMatch
    XCTAssertTrue(active.waitForExistence(timeout: 10))
    XCTAssertEqual(active.label, title)
  }

  @MainActor
  private func reveal(_ element: XCUIElement, in app: XCUIApplication, startingAtTop: Bool = false)
  {
    if startingAtTop {
      for _ in 0..<4 where !element.isHittable { app.swipeDown() }
    }
    for _ in 0..<4 where !element.isHittable { app.swipeUp() }
    XCTAssertTrue(element.isHittable)
  }

  @MainActor
  private func attach(_ name: String, app: XCUIApplication) {
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }
}
