import XCTest

/// Drives the whole app on a simulated iPhone, with real taps and swipes.
final class RunnerTests: XCTestCase {
  let app = XCUIApplication()

  override func setUp() {
    app.launch()
  }

  /// Keeps a picture of the screen with the results.
  func picture(_ name: String) {
    let one = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    one.name = name
    one.lifetime = .keepAlways
    add(one)
  }

  func keep(_ name: String, _ words: String) {
    let one = XCTAttachment(string: words)
    one.name = name
    one.lifetime = .keepAlways
    add(one)
    print("KEPT \(name): \(words)")
  }

  /// The counter above the page. A screen reader calls it "3 of 50 Reels".
  func counter(_ kind: String) -> XCUIElement {
    app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "\\d+ of \\d+ \(kind)")).firstMatch
  }

  func count(_ kind: String) -> Int? {
    let one = counter(kind)
    return one.waitForExistence(timeout: 5) ? Int(one.label.prefix { $0.isNumber }) : nil
  }

  /// Goes back to the start and keeps what is in the notes.
  func notes(_ name: String) {
    app.buttons["Back to Cuedot"].tap()
    app.buttons["What Cuedot saw"].tap()
    sleep(1)
    keep(name, app.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "\n"))
    picture(name)
  }

  /// A page that works like Instagram's Reels. The real ones need a login.
  func testPretendReels() {
    picture("pretend 0 start")
    app.buttons["Open pretend Reels"].tap()
    XCTAssertNotNil(count("Reels"))
    sleep(4)
    XCTAssertEqual(count("Reels"), 1, "the first one counts")
    app.swipeUp()
    picture("pretend 1 the next one runs")
    sleep(4)
    XCTAssertEqual(count("Reels"), 2, "a swipe brings the next one")
    app.swipeUp(velocity: .fast)
    app.swipeUp(velocity: .fast)
    sleep(4)
    XCTAssertEqual(count("Reels"), 3, "the one that was skipped does not count")
    app.swipeDown(velocity: .fast)
    app.swipeDown(velocity: .fast)
    sleep(4)
    XCTAssertEqual(count("Reels"), 3, "going back does not count again")

    let dot = counter("Reels")
    dot.press(forDuration: 0.1, thenDragTo: app.webViews.firstMatch.links["Open the app"].firstMatch)
    sleep(1)
    picture("pretend 2 the counter was dragged")
    XCTAssertLessThan(dot.frame.midX, app.frame.midX, "the counter went to the other side")
    app.swipeUp()
    sleep(4)
    XCTAssertEqual(count("Reels"), 4, "the page still takes swipes, and the skipped one can count now")

    app.webViews.firstMatch.links["Open the app"].firstMatch.tap()
    sleep(2)
    XCTAssertEqual(app.state, .runningForeground, "no jump to the real app")
    XCUIDevice.shared.press(.home)
    sleep(3)
    app.activate()
    sleep(2)
    XCTAssertEqual(count("Reels"), 4, "still there after another app was in front")
    picture("pretend 3 end")
    notes("pretend 4 notes")
  }

  /// The real page. It needs the internet and can change, so this only looks and keeps pictures.
  func testYouTube() {
    app.buttons["Open YouTube"].tap()
    sleep(12)
    picture("youtube 0 start")
    let shorts = app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label == 'Shorts'")).firstMatch
    if shorts.waitForExistence(timeout: 10) { shorts.tap() }
    sleep(8)
    picture("youtube 1 Shorts")
    keep("youtube 1 count", "\(count("Shorts") ?? -1)")
    for n in 2...5 {
      app.swipeUp()
      sleep(5)
      picture("youtube \(n) after a swipe")
      keep("youtube \(n) count", "\(count("Shorts") ?? -1)")
    }
    notes("youtube 6 notes")
  }

  /// Shows the login. It never types anything into it.
  func testInstagram() {
    app.buttons["Open Instagram"].tap()
    sleep(12)
    picture("instagram 0 start")
    let field = app.webViews.firstMatch.textFields.firstMatch
    if field.waitForExistence(timeout: 5) {
      field.tap()
      sleep(2)
      picture("instagram 1 keyboard")
    }
    notes("instagram 2 notes")
  }
}
