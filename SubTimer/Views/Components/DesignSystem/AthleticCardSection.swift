//
//  AthleticCardSection.swift
//  SubTimer
//
//  Athletic Utility (#99): a List section drawn as one grouped card, with a
//  `surfaceContainer` fill, 16pt corners and a 0.5pt `outlineVariant` border.
//
//  The card is painted row by row with `.listRowBackground`, so the rows stay
//  plain `List` rows: `.swipeActions` and `onMove` keep working (ADR-0017).
//  Each row says where it sits with a `CardRowPosition`:
//
//      ForEach(Array(players.enumerated()), id: \.element.id) { index, player in
//          row(player)
//              .athleticCardRow(CardRowPosition(index: index, count: players.count))
//      }
//      .onMove(perform: move)
//
//  Hide the list's own background with `.scrollContentBackground(.hidden)`
//  and put `AthleticColor.surface` behind it.
//

import SwiftUI

private enum AthleticCardMetrics {
    static let cornerRadius: CGFloat = 16
    static let borderWidth: CGFloat = 0.5
    static let sideMargin: CGFloat = 16
    static let contentInset: CGFloat = 16
}

/// The card's border around one row: the side edges always, the top and bottom
/// edges only where the card starts or ends.
private struct CardRowOutline: Shape {
    let position: CardRowPosition
    /// Keeps the stroke inside the row: half the line width.
    let inset: CGFloat

    func path(in fullRect: CGRect) -> Path {
        // Inset the sides, and the top or bottom only where the border closes.
        let rect = CGRect(
            x: fullRect.minX + inset,
            y: fullRect.minY + (position.isTop ? inset : 0),
            width: fullRect.width - inset * 2,
            height: fullRect.height - (position.isTop ? inset : 0) - (position.isBottom ? inset : 0))
        let radius = min(AthleticCardMetrics.cornerRadius, rect.height / 2, rect.width / 2)
        let topRadius = position.isTop ? radius : 0
        let bottomRadius = position.isBottom ? radius : 0
        var path = Path()

        // Left edge, from the bottom up, then across the top if the card starts here.
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - bottomRadius))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + topRadius))
        if position.isTop {
            path.addArc(
                tangent1End: CGPoint(x: rect.minX, y: rect.minY),
                tangent2End: CGPoint(x: rect.minX + topRadius, y: rect.minY), radius: topRadius)
            path.addLine(to: CGPoint(x: rect.maxX - topRadius, y: rect.minY))
            path.addArc(
                tangent1End: CGPoint(x: rect.maxX, y: rect.minY),
                tangent2End: CGPoint(x: rect.maxX, y: rect.minY + topRadius), radius: topRadius)
        } else {
            path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        }

        // Right edge, down, then across the bottom if the card ends here.
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - bottomRadius))
        if position.isBottom {
            path.addArc(
                tangent1End: CGPoint(x: rect.maxX, y: rect.maxY),
                tangent2End: CGPoint(x: rect.maxX - bottomRadius, y: rect.maxY), radius: bottomRadius)
            path.addLine(to: CGPoint(x: rect.minX + bottomRadius, y: rect.maxY))
            path.addArc(
                tangent1End: CGPoint(x: rect.minX, y: rect.maxY),
                tangent2End: CGPoint(x: rect.minX, y: rect.maxY - bottomRadius), radius: bottomRadius)
        }
        return path
    }
}

/// One row's slice of the card.
struct AthleticCardRowBackground: View {
    let position: CardRowPosition

    var body: some View {
        let radius = AthleticCardMetrics.cornerRadius
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: position.isTop ? radius : 0,
            bottomLeadingRadius: position.isBottom ? radius : 0,
            bottomTrailingRadius: position.isBottom ? radius : 0,
            topTrailingRadius: position.isTop ? radius : 0)
        shape
            .fill(AthleticColor.surfaceContainer)
            .overlay {
                CardRowOutline(position: position, inset: AthleticCardMetrics.borderWidth / 2)
                    .stroke(AthleticColor.outlineVariant, lineWidth: AthleticCardMetrics.borderWidth)
            }
            .overlay(alignment: .bottom) {
                if position.showsDivider {
                    Rectangle()
                        .fill(AthleticColor.outlineVariant)
                        .frame(height: AthleticCardMetrics.borderWidth)
                        .padding(.leading, AthleticCardMetrics.contentInset)
                }
            }
            .padding(.horizontal, AthleticCardMetrics.sideMargin)
    }
}

extension View {
    /// Draws this `List` row as its slice of an Athletic grouped card.
    func athleticCardRow(_ position: CardRowPosition) -> some View {
        listRowBackground(AthleticCardRowBackground(position: position))
            .listRowSeparator(.hidden)
            .listRowInsets(
                EdgeInsets(
                    top: 8,
                    leading: AthleticCardMetrics.sideMargin + AthleticCardMetrics.contentInset,
                    bottom: 8,
                    trailing: AthleticCardMetrics.sideMargin + AthleticCardMetrics.contentInset))
    }
}

// MARK: - Preview

private struct AthleticCardSectionGallery: View {
    @State private var names = ["Ava Chen", "Sam Ortiz", "Mia Lopez", "Lee Park"]

    var body: some View {
        List {
            Section {
                ForEach(Array(names.enumerated()), id: \.element) { index, name in
                    HStack(spacing: 12) {
                        PlayerAvatar(name: name, isOnField: index < 2)
                        Text(name)
                            .font(.bodyLarge)
                            .foregroundStyle(AthleticColor.onSurface)
                        Spacer()
                        TimerReadout(value: "2:0\(index)", caption: "Stint")
                    }
                    .athleticCardRow(CardRowPosition(index: index, count: names.count))
                    .swipeActions {
                        Button("Out", systemImage: "bandage") {}
                    }
                }
                .onMove { names.move(fromOffsets: $0, toOffset: $1) }
            } header: {
                SectionHeader(title: "Active", count: names.count, systemImage: "figure.run")
            }

            Section {
                Text("Only row")
                    .font(.bodyLarge)
                    .athleticCardRow(.only)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AthleticColor.surface)
    }
}

#Preview("Light") {
    AthleticCardSectionGallery()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    AthleticCardSectionGallery()
        .preferredColorScheme(.dark)
}
