import CoreGraphics

public enum Direction: Equatable, Sendable {
    case left, right
}

public struct Snap: Equatable, Sendable {
    public let side: Direction
    public let fractionIndex: Int

    public init(side: Direction, fractionIndex: Int) {
        self.side = side
        self.fractionIndex = fractionIndex
    }
}

public struct Placement: Equatable, Sendable {
    public let frame: CGRect
    public let snap: Snap?
}

/// All rects share one coordinate space; which way y points does not matter.
public enum Layout {
    public static let fractions: [CGFloat] = [1.0 / 2, 1.0 / 3, 2.0 / 3]
    static let tolerance: CGFloat = 12

    /// `lastSnap` is what the caller knows the window to be, for windows that
    /// could not take the exact size asked of them (terminals, minimum widths).
    public static func place(
        window: CGRect,
        screens: [CGRect],
        direction: Direction,
        lastSnap: Snap? = nil
    ) -> Placement? {
        let ordered = screens.sorted { ($0.minX, $0.minY) < ($1.minX, $1.minY) }
        guard let index = screenIndex(for: window, in: ordered) else { return nil }
        let screen = ordered[index]
        let known = lastSnap ?? detectSnap(window: window, screen: screen)

        let neighbour = direction == .left ? index - 1 : index + 1
        if ordered.indices.contains(neighbour) {
            let target = ordered[neighbour]
            if let known {
                return Placement(frame: snapped(to: target, known), snap: known)
            }
            return Placement(frame: proportional(window, from: screen, to: target), snap: nil)
        }

        let next: Snap
        if let known, known.side == direction {
            next = Snap(side: direction, fractionIndex: (known.fractionIndex + 1) % fractions.count)
        } else {
            next = Snap(side: direction, fractionIndex: 0)
        }
        return Placement(frame: snapped(to: screen, next), snap: next)
    }

    /// Fills the screen in that direction, or the current one when there is none
    /// or no direction is given.
    public static func maximize(window: CGRect, screens: [CGRect], direction: Direction? = nil) -> Placement? {
        let ordered = screens.sorted { ($0.minX, $0.minY) < ($1.minX, $1.minY) }
        guard let index = screenIndex(for: window, in: ordered) else { return nil }
        var target = ordered[index]
        if let direction {
            let neighbour = direction == .left ? index - 1 : index + 1
            if ordered.indices.contains(neighbour) { target = ordered[neighbour] }
        }
        return Placement(frame: target, snap: nil)
    }

    public static func snapped(to screen: CGRect, _ snap: Snap) -> CGRect {
        let width = (screen.width * fractions[snap.fractionIndex]).rounded()
        let x = snap.side == .left ? screen.minX : screen.maxX - width
        return CGRect(x: x, y: screen.minY, width: width, height: screen.height)
    }

    public static func detectSnap(window: CGRect, screen: CGRect) -> Snap? {
        let fullHeight = abs(window.minY - screen.minY) <= tolerance
            && abs(window.height - screen.height) <= tolerance
        guard fullHeight else { return nil }
        for side in [Direction.left, .right] {
            for index in fractions.indices {
                let candidate = snapped(to: screen, Snap(side: side, fractionIndex: index))
                let matches = abs(window.minX - candidate.minX) <= tolerance
                    && abs(window.width - candidate.width) <= tolerance
                if matches { return Snap(side: side, fractionIndex: index) }
            }
        }
        return nil
    }

    static func screenIndex(for window: CGRect, in screens: [CGRect]) -> Int? {
        guard !screens.isEmpty else { return nil }
        let centre = CGPoint(x: window.midX, y: window.midY)
        if let index = screens.firstIndex(where: { $0.contains(centre) }) { return index }

        func overlap(_ screen: CGRect) -> CGFloat {
            let shared = screen.intersection(window)
            return shared.isNull ? 0 : shared.width * shared.height
        }
        func distance(_ screen: CGRect) -> CGFloat {
            let dx = max(screen.minX - centre.x, 0, centre.x - screen.maxX)
            let dy = max(screen.minY - centre.y, 0, centre.y - screen.maxY)
            return dx * dx + dy * dy
        }
        if let best = screens.indices.max(by: { overlap(screens[$0]) < overlap(screens[$1]) }),
           overlap(screens[best]) > 0 {
            return best
        }
        return screens.indices.min(by: { distance(screens[$0]) < distance(screens[$1]) })
    }

    static func proportional(_ window: CGRect, from source: CGRect, to target: CGRect) -> CGRect {
        let width = min(window.width / source.width, 1) * target.width
        let height = min(window.height / source.height, 1) * target.height
        let x = target.minX + (window.minX - source.minX) / source.width * target.width
        let y = target.minY + (window.minY - source.minY) / source.height * target.height
        let clampedX = min(max(x, target.minX), target.maxX - width)
        let clampedY = min(max(y, target.minY), target.maxY - height)
        return CGRect(x: clampedX.rounded(), y: clampedY.rounded(), width: width.rounded(), height: height.rounded())
    }
}
