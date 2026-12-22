import Testing
@testable import SevenTermCore

@Suite struct TabReorderTests {
    /// Slots: 0–80, 82–282, 284–364, 366–446.
    private func drag(_ index: Int, by translation: Double) -> TabReorder {
        TabReorder(widths: [80, 200, 80, 80], spacing: 2, from: index, translation: translation)
    }

    @Test func aSmallDragStaysInPlace() {
        let d = drag(0, by: 20)
        #expect(d.destination == 0)
        #expect((0..<4).map(d.offset) == [20, 0, 0, 0])
    }

    @Test func passingANeighboursMiddleTakesItsPlace() {
        // The middle of the second tab is at 182; the first tab's right edge
        // starts at 80.
        #expect(drag(0, by: 102).destination == 0)
        #expect(drag(0, by: 103).destination == 1)
        // Only the tab passed moves, by the width of the one dragged.
        #expect((0..<4).map(drag(0, by: 103).offset) == [103, -82, 0, 0])
    }

    @Test func draggingLeftMovesThePassedTabsRight() {
        let d = drag(3, by: -200)
        #expect(d.destination == 1)
        #expect((0..<4).map(d.offset) == [0, 82, 82, -200])
    }

    @Test func aWideTabMovesOthersByItsOwnWidth() {
        let d = drag(1, by: 60)
        #expect(d.destination == 2)
        #expect((0..<4).map(d.offset) == [0, 60, -202, 0])
    }

    @Test func theDraggedTabStopsAtEitherEnd() {
        let right = drag(0, by: 5000)
        #expect(right.destination == 3)
        #expect(right.offset(at: 0) == 366)
        let left = drag(2, by: -5000)
        #expect(left.destination == 0)
        #expect(left.offset(at: 2) == -284)
    }

    /// A steady drag never flips back, and coming back undoes it at the same
    /// points: the place depends only on how far the tab has moved.
    @Test(arguments: 0..<4) func aSteadyDragNeverFlipsBack(index: Int) {
        let there = stride(from: -500.0, through: 500, by: 1).map { drag(index, by: $0).destination }
        #expect(there == there.sorted())
        #expect(there.first == 0)
        #expect(there.last == 3)
    }

    @Test func aSingleTabCannotMove() {
        let d = TabReorder(widths: [80], spacing: 2, from: 0, translation: 50)
        #expect(d.destination == 0)
        #expect(d.offset(at: 0) == 0)
    }

    @Test func anIndexOutOfRangeMovesNothing() {
        let d = TabReorder(widths: [80, 80], spacing: 2, from: 5, translation: 50)
        #expect(d.destination == 5)
        #expect(d.offset(at: 0) == 0)
        #expect(d.offset(at: 5) == 0)
    }
}
