/// A tab being dragged along the tab bar: where it would land, and how far
/// each tab is drawn from its own slot meanwhile. The tabs' real order doesn't
/// change until the drag ends, so everything here is worked out from slots
/// that stay still. (Reordering during the drag moves tabs under the pointer,
/// which sets off the next reorder, and the tabs flicker back and forth.)
public struct TabReorder: Equatable, Sendable {
    /// The dragged tab's place now, and the one it would take if let go.
    public let from: Int
    public let destination: Int
    /// How far the dragged tab has moved, stopping at the first and last slots.
    private let translation: Double
    /// What a passed tab moves by to fill the gap: the dragged tab's width.
    private let step: Double

    /// `widths` are the tabs' widths in order; `translation` is how far the
    /// pointer has moved since the drag began.
    public init(widths: [Double], spacing: Double, from: Int, translation: Double) {
        self.from = from
        guard widths.indices.contains(from) else {
            destination = from
            self.translation = 0
            step = 0
            return
        }
        var slots: [(left: Double, right: Double)] = []
        var x = 0.0
        for width in widths {
            slots.append((x, x + width))
            x += width + spacing
        }
        let slot = slots[from]
        let moved = min(max(translation, -slot.left), slots[slots.count - 1].right - slot.right)
        self.translation = moved
        step = widths[from] + spacing

        // A tab is passed once the dragged tab's leading edge crosses its middle.
        var destination = from
        for (index, other) in slots.enumerated() {
            let middle = (other.left + other.right) / 2
            if index > from, slot.right + moved > middle { destination += 1 }
            if index < from, slot.left + moved < middle { destination -= 1 }
        }
        self.destination = destination
    }

    /// How far from its own slot to draw the tab at `index`.
    public func offset(at index: Int) -> Double {
        if index == from { return translation }
        if index > from, index <= destination { return -step }
        if index < from, index >= destination { return step }
        return 0
    }
}
