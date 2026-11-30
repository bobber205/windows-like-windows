import CoreGraphics
import Testing
@testable import WindowGeometry

private let left = CGRect(x: 0, y: 25, width: 1920, height: 1055)
private let right = CGRect(x: 1920, y: 25, width: 1728, height: 1050)
private let both = [right, left]

private let leftHalf = Snap(side: .left, fractionIndex: 0)
private let leftThird = Snap(side: .left, fractionIndex: 1)
private let leftTwoThirds = Snap(side: .left, fractionIndex: 2)
private let rightHalf = Snap(side: .right, fractionIndex: 0)

@Test func movesToTheScreenInThatDirection() {
    let window = CGRect(x: 2400, y: 200, width: 864, height: 525)
    let placement = Layout.place(window: window, screens: both, direction: .left)
    #expect(placement?.snap == nil)
    #expect(placement?.frame == CGRect(x: 533, y: 201, width: 960, height: 528))
}

@Test func halvesWhenThereIsNoScreenInThatDirection() {
    let window = CGRect(x: 300, y: 200, width: 900, height: 600)
    let placement = Layout.place(window: window, screens: both, direction: .left)
    #expect(placement?.snap == leftHalf)
    #expect(placement?.frame == CGRect(x: 0, y: 25, width: 960, height: 1055))
}

@Test func halvesAgainstTheRightEdgeOfTheRightScreen() {
    let window = CGRect(x: 2400, y: 200, width: 864, height: 525)
    let placement = Layout.place(window: window, screens: both, direction: .right)
    #expect(placement?.snap == rightHalf)
    #expect(placement?.frame == CGRect(x: 2784, y: 25, width: 864, height: 1050))
}

@Test func repeatedPressesCycleHalfThirdTwoThirds() {
    var window = CGRect(x: 300, y: 200, width: 900, height: 600)
    var seen: [Snap?] = []
    for _ in 0..<4 {
        let placement = Layout.place(window: window, screens: both, direction: .left)!
        seen.append(placement.snap)
        window = placement.frame
    }
    #expect(seen == [leftHalf, leftThird, leftTwoThirds, leftHalf])
    #expect(Layout.snapped(to: left, leftThird).width == 640)
    #expect(Layout.snapped(to: left, leftTwoThirds).width == 1280)
}

@Test func snappedWindowKeepsItsSnapOnTheOtherScreen() {
    let window = Layout.snapped(to: left, leftHalf)
    let placement = Layout.place(window: window, screens: both, direction: .right)
    #expect(placement?.snap == leftHalf)
    #expect(placement?.frame == CGRect(x: 1920, y: 25, width: 864, height: 1050))
}

@Test func oppositeSideSnapStartsAtHalf() {
    let window = Layout.snapped(to: right, Snap(side: .left, fractionIndex: 1))
    let placement = Layout.place(window: window, screens: both, direction: .right)
    #expect(placement?.snap == rightHalf)
}

@Test func hintWinsWhenTheWindowCouldNotTakeTheExactSize() {
    let stubborn = CGRect(x: 0, y: 25, width: 1100, height: 1055)
    #expect(Layout.detectSnap(window: stubborn, screen: left) == nil)
    let placement = Layout.place(window: stubborn, screens: both, direction: .left, lastSnap: leftHalf)
    #expect(placement?.snap == leftThird)
}

@Test func singleScreenCyclesInBothDirections() {
    let window = CGRect(x: 300, y: 200, width: 900, height: 600)
    #expect(Layout.place(window: window, screens: [left], direction: .left)?.snap == leftHalf)
    #expect(Layout.place(window: window, screens: [left], direction: .right)?.snap == rightHalf)
}

@Test func threeScreensStepOneAtATime() {
    let far = CGRect(x: 3648, y: 0, width: 1920, height: 1080)
    let window = CGRect(x: 100, y: 100, width: 960, height: 528)
    let first = Layout.place(window: window, screens: [far, right, left], direction: .right)!
    #expect(right.contains(CGPoint(x: first.frame.midX, y: first.frame.midY)))
    let second = Layout.place(window: first.frame, screens: [far, right, left], direction: .right)!
    #expect(far.contains(CGPoint(x: second.frame.midX, y: second.frame.midY)))
}

@Test func windowOffEveryScreenUsesTheNearestOne() {
    let window = CGRect(x: -3000, y: 100, width: 400, height: 300)
    let placement = Layout.place(window: window, screens: both, direction: .left)
    #expect(placement?.snap == leftHalf)
}

@Test func noScreensMeansNoPlacement() {
    let window = CGRect(x: 0, y: 0, width: 400, height: 300)
    #expect(Layout.place(window: window, screens: [], direction: .left) == nil)
}

@Test func maximizeFillsTheScreenInThatDirection() {
    let window = CGRect(x: 300, y: 200, width: 900, height: 600)
    #expect(Layout.maximize(window: window, screens: both, direction: .right)?.frame == right)
    #expect(Layout.maximize(window: Layout.snapped(to: right, rightHalf), screens: both, direction: .left)?.frame == left)
}

@Test func maximizeFillsTheCurrentScreenWhenThereIsNoneInThatDirection() {
    let window = CGRect(x: 300, y: 200, width: 900, height: 600)
    let placement = Layout.maximize(window: window, screens: both, direction: .left)
    #expect(placement?.frame == left)
    #expect(placement?.snap == nil)
}

@Test func maximizeWithoutADirectionFillsTheCurrentScreen() {
    let window = CGRect(x: 2400, y: 200, width: 864, height: 525)
    #expect(Layout.maximize(window: window, screens: both)?.frame == right)
}
