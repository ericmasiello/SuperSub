//
//  CardRowPositionTests.swift
//  SubTimerTests
//

@testable import SubTimer
import Testing

struct CardRowPositionTests {
    @Test func singleRowIsTheOnlyRow() {
        let position = CardRowPosition(index: 0, count: 1)

        #expect(position == .only)
        #expect(position.isTop)
        #expect(position.isBottom)
        #expect(position.showsDivider == false)
    }

    @Test func rowsOfALongerCard() {
        #expect(CardRowPosition(index: 0, count: 3) == .first)
        #expect(CardRowPosition(index: 1, count: 3) == .middle)
        #expect(CardRowPosition(index: 2, count: 3) == .last)
    }

    @Test func twoRowsAreFirstAndLast() {
        #expect(CardRowPosition(index: 0, count: 2) == .first)
        #expect(CardRowPosition(index: 1, count: 2) == .last)
    }

    @Test func edgesAndDividers() {
        #expect(CardRowPosition.first.isTop)
        #expect(CardRowPosition.first.isBottom == false)
        #expect(CardRowPosition.first.showsDivider)

        #expect(CardRowPosition.middle.isTop == false)
        #expect(CardRowPosition.middle.isBottom == false)
        #expect(CardRowPosition.middle.showsDivider)

        #expect(CardRowPosition.last.isTop == false)
        #expect(CardRowPosition.last.isBottom)
        #expect(CardRowPosition.last.showsDivider == false)
    }
}
