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

  func count(_ kind: String, patience: TimeInterval = 5) -> Int? {
    let one = counter(kind)
    return one.waitForExistence(timeout: patience) ? Int(one.label.prefix { $0.isNumber }) : nil
  }

  /// A place on the page, measured from its lower left corner.
  func place(_ right: CGFloat, _ up: CGFloat) -> XCUICoordinate {
    app.webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 1)).withOffset(CGVector(dx: right, dy: -up))
  }

  /// Opens one of the pages. Right after a slow start, the simulated iPhone can lose a tap.
  func open(_ button: String) {
    for n in 1...3 {
      app.buttons[button].tap()
      if app.buttons["Back to Cuedot"].waitForExistence(timeout: 10) { return }
      print("KEPT tap \(n) on \(button) did nothing")
    }
    XCTFail("\(button) does not open")
  }

  /// Taps on something in the page, if it is there. The first page takes long on GitHub's Mac.
  func tapInPage(_ label: String) {
    let one = app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    if one.waitForExistence(timeout: 60) { one.tap() } else { print("KEPT not in the page: \(label)") }
  }

  /// Goes back to the start and keeps what is in the notes.
  @discardableResult
  func notes(_ name: String) -> String {
    app.buttons["Back to Cuedot"].tap()
    app.buttons["What Cuedot saw"].tap()
    sleep(1)
    let words = app.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "\n")
    keep(name, words)
    picture(name)
    return words
  }

  /// A page that works like Instagram's Reels. The real ones need a login.
  func testPretendReels() {
    picture("pretend 0 start")
    open("Open pretend Reels")
    XCTAssertNotNil(count("Reels", patience: 60))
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
    dot.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.1, thenDragTo: place(90, 250))
    sleep(1)
    picture("pretend 2 the counter was dragged")
    XCTAssertLessThan(dot.frame.midX, app.frame.midX, "the counter went to the other side")
    app.swipeUp()
    sleep(4)
    XCTAssertEqual(count("Reels"), 4, "the page still takes swipes, and the skipped one can count now")

    place(80, 86).tap() // "Open the app"
    sleep(2)
    XCTAssertEqual(app.state, .runningForeground, "no jump to the real app")
    XCUIDevice.shared.press(.home)
    sleep(3)
    app.activate()
    sleep(2)
    XCTAssertEqual(count("Reels"), 4, "still there after another app was in front")
    picture("pretend 3 end")
    XCTAssertTrue(notes("pretend 4 notes").contains("stopped a jump to instagram"))
  }

  /// A tap that leads to another site, like the last step of a login. Cuedot has to open that page itself.
  func testAnotherSite() {
    open("Open pretend Reels")
    XCTAssertNotNil(count("Reels", patience: 60))
    place(260, 86).tap() // "Another site"
    sleep(10)
    picture("another site 0")
    // Google's login page only has to open. Nothing is typed into it.
    tapInPage("You")
    sleep(4)
    tapInPage("Sign in")
    sleep(8)
    picture("another site 1 login")
    let words = notes("another site 2 notes")
    XCTAssertEqual(words.components(separatedBy: "kept youtube.com in Cuedot").count, 2, "exactly once, not in a circle")
    XCTAssertTrue(words.contains("youtube.com /,"), "and the page is there")
  }

  /// The real page. It needs the internet and can change, so this only looks and keeps pictures.
  func testYouTube() {
    open("Open YouTube")
    sleep(12)
    picture("youtube 0 start")
    tapInPage("Shorts")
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
    for n in 1...3 {
      app.swipeUp()
      sleep(1)
      keep("youtube 6 notes, part \(n + 1)", app.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "\n"))
    }
  }

  /// The same in Safari, to tell apart what comes from YouTube and what from Cuedot.
  func testSafari() {
    guard #available(iOS 16.4, *) else { return }
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    safari.open(URL(string: "https://m.youtube.com/shorts")!)
    sleep(15)
    picture("youtube 7 Safari")
    for n in 1...3 {
      safari.swipeUp()
      sleep(6)
      picture("youtube 7 Safari after swipe \(n)")
    }
  }

  /// Instagram without a login: one real Reel, then the login page. Nothing is typed into it.
  func testInstagram() {
    open("Open pretend Reels")
    XCTAssertNotNil(count("Reels", patience: 60))
    app.webViews.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 80, dy: 38)).tap() // "A real Reel"
    sleep(15)
    picture("instagram 0 a real Reel")
    keep("instagram 0 count", "\(count("Reels") ?? -1)")
    app.buttons["Back to Cuedot"].tap()

    open("Open Instagram")
    sleep(12)
    picture("instagram 0 start")
    // The page's own button wants to go to the real app, or to the App Store to get it.
    tapInPage("Open Instagram")
    sleep(6)
    picture("instagram 1 after its button for the real app")
    XCTAssertEqual(app.state, .runningForeground, "no jump to the real app or the App Store")
    tapInPage("Log in")
    sleep(6)
    picture("instagram 2 login")
    let field = app.webViews.firstMatch.textFields.firstMatch
    if field.waitForExistence(timeout: 5) {
      field.tap()
      sleep(2)
      picture("instagram 3 keyboard")
    }
    notes("instagram 4 notes")
  }
}
