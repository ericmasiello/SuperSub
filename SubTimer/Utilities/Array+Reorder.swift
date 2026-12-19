//
//  Array+Reorder.swift
//  SubTimer
//
//  The array math behind drag-to-reorder on the Timer screen (#41), kept
//  free of SwiftUI so `GameManager` can use it.
//

import Foundation

extension Array {
    /// Moves the elements at `source` so they sit before `destination`, in
    /// their relative order: the same result as SwiftUI's
    /// `move(fromOffsets:toOffset:)`, which is what `.onMove` passes.
    /// Offsets outside the array are ignored.
    nonisolated mutating func moveElements(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moving = source.filter { indices.contains($0) }.map { self[$0] }
        var remaining = enumerated().filter { !source.contains($0.offset) }.map(\.element)
        let insertionIndex = destination - source.count(in: 0 ..< destination)
        remaining.insert(contentsOf: moving, at: Swift.min(Swift.max(insertionIndex, 0), remaining.count))
        self = remaining
    }
}

extension Array where Element: Hashable {
    /// This array with the elements of `subset` put in `subset`'s order,
    /// taking only the slots they already held, so every other element keeps
    /// its place. Elements of `subset` not already here are appended.
    ///
    /// A section on screen shows only part of a stored order (the current
    /// participants), so a reorder must not drop the rest: for Active, the
    /// order is also who's Active.
    nonisolated func reorderingSubset(_ subset: [Element]) -> [Element] {
        let members = Set(subset)
        var unplaced = subset[...]
        var result = compactMap { element in
            members.contains(element) ? unplaced.popFirst() : element
        }
        result.append(contentsOf: unplaced)
        return result
    }
}
