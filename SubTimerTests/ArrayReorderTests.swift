//
//  ArrayReorderTests.swift
//  SubTimerTests
//
//  The array math behind drag-to-reorder on the Timer screen (#41).
//

import Foundation
@testable import SubTimer
import Testing

struct ArrayReorderTests {
    @Test func moveElementsMatchesOnMoveOffsets() {
        var letters = ["a", "b", "c", "d"]
        letters.moveElements(fromOffsets: IndexSet(integer: 0), toOffset: 4)
        #expect(letters == ["b", "c", "d", "a"])

        letters = ["a", "b", "c", "d"]
        letters.moveElements(fromOffsets: IndexSet([1, 3]), toOffset: 0)
        #expect(letters == ["b", "d", "a", "c"])
    }

    @Test func moveElementsIgnoresOffsetsOutsideTheArray() {
        var letters = ["a", "b"]
        letters.moveElements(fromOffsets: IndexSet(integer: 5), toOffset: 0)
        #expect(letters == ["a", "b"])
    }

    @Test func reorderingSubsetLeavesOtherElementsInPlace() {
        let stored = ["a", "x", "b", "y", "c"]
        #expect(stored.reorderingSubset(["c", "a", "b"]) == ["c", "x", "a", "y", "b"])
    }

    @Test func reorderingSubsetAppendsElementsNotAlreadyStored() {
        #expect(["a", "x"].reorderingSubset(["new", "a"]) == ["new", "x", "a"])
    }

    @Test func reorderingSubsetOfAnEmptyArrayIsTheSubset() {
        #expect([String]().reorderingSubset(["a", "b"]) == ["a", "b"])
    }
}
