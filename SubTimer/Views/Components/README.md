# Components Directory

**Purpose**: Reusable SwiftUI components for the SubTimer application  
**Total Components**: 21  
**Total Preview States**: 105  

---

## Overview

This directory contains all extracted UI components from the main views (TimerView and SettingsView). Each component is focused on a single responsibility and follows consistent architectural patterns.

---

## Directory Structure

```
Components/
├── Timer/          (timer screen UI)
├── Players/        (player display, plus shared section styling)
├── Settings/       (10 components - settings screen UI)
├── DesignSystem/   (Athletic Utility building blocks, #99)
└── README.md       (this file)
```

---

## Component Categories

### Timer Components
Located in `Timer/` directory - Components specific to the timer screen

1. **TimerCardView** (3 previews)
   - The clock card (#100): progress bar toward the Preferred Play Time,
     "Elapsed Time"/"Overtime" caption, clock, Preferred Play Time line,
     and the Reset and Start/Pause buttons

2. **TimerScreenHeader** (2 previews)
   - The "Super Sub" header with the soccer-ball mark, scrolling in the
     screen's `List` in place of a large navigation title

3. **SubstitutionButtonView** (4 previews)
   - The full-width Substitute button, pinned on a material blur

4. **ManualSubstitutionSheetView** (97 lines, 4 previews)
   - Player selection sheet for manual substitutions, opened by an Active
     row's "Sub Out" swipe action

The player actions sheet and the compact timer bar were removed in #41
(ADR-0017): rows use swipe actions, and the play time shows in the
navigation bar's title spot.

---

### Player Components (7)
Located in `Players/` directory - Shared player display components

6. **AthleticPlayerRow** (3 previews)
   - The layout every row shares (#100): avatar, name, status chip,
     position and Guest marker, a `TimerReadout`, and an optional row
     button

7. **ActivePlayerRowView** (2 previews)
   - Active row: filled avatar, "Next Out" chip, position, Stint clock

8. **BenchPlayerRowView** (2 previews)
   - Bench row: muted avatar, "Next Up" chip, total play time, "+" Activate

9. **TemporarilyOutPlayerRowView** (1 preview)
   - Temporarily Out row with its "Return to Bench" button

10. **ActivePlayersSectionView** (7 previews)
    - Complete active players section

11. **BenchSectionView** (6 previews)
    - Complete bench section

12. **TemporarilyOutSectionView** (4 previews)
    - Complete temporarily out section

Each section is one Athletic grouped card, painted row by row with
`.athleticCardRow`.

`PlayerSectionStyle.swift` holds what the three sections share in the Timer
screen's one `List` (#41): `PlayerSectionHeader`, the list style (edit mode
only in Reorder mode), and the "Out" swipe action,
`TemporarilyOutSwipeButton` (ADR-0017).

---

### Settings Components (10)
Located in `Settings/` directory - Components specific to the settings screen

12. **SettingsPlayerRowView** (99 lines, 4 previews)
    - Individual player row in settings

13. **PlayerListSectionView** (109 lines, 4 previews)
    - Player list with CRUD operations

14. **AddPlayerSheetView** (83 lines, 4 previews)
    - Sheet for adding new players

15. **EditPlayerSheetView** (167 lines, 4 previews)
    - Sheet for editing player details

16. **ActivePlayersStepperView** (91 lines, 5 previews)
    - Stepper for active player count

17. **PreferredTimePickerView** (91 lines, 5 previews)
    - Picker for preferred play time

18. **ConfigurationSectionView** (107 lines, 5 previews)
    - Complete configuration section

19. **SessionRowView** (121 lines, 5 previews)
    - Individual session row display

20. **SessionHistoryView** (120 lines, 4 previews)
    - Session history list

21. **SessionManagementSectionView** (75 lines, 3 previews)
    - Session management section

**Total**: 1063 lines, 43 preview states

---

### Design System Components
Located in `DesignSystem/` directory - the Athletic Utility redesign's shared
building blocks (#98, #99). Each has light and dark previews.

- **PlayerAvatar**: initials (`PlayerInitials`) in a 48pt circle, `primary` when the player is Active
- **StatusChip**: a `.warning` or `.positive` pill in `labelCaps`
- **TimerReadout**: a JetBrains Mono time with a caps caption; takes the Overtime color
- **SectionHeader**: title, muted count, trailing SF Symbol
- **AthleticButtonStyles**: `.athleticPrimary`, `.athleticGhost`, `.athleticDestructive`
- **AthleticCardSection**: `.athleticCardRow(_:)` paints a `List` section as one
  grouped card, row by row, so `.swipeActions` and `onMove` keep working (ADR-0017)

The tokens they use live in `SubTimer/DesignSystem/`: `AthleticColor` (the
`DesignSystem.xcassets` color sets, light and dark), the type scale on `Font`
(`AthleticFont.swift`) and the bundled fonts with their OFL licenses. That
folder's Swift, catalog and fonts are also members of the ActiveBench target.

---

## Design Principles

### 1. Single Responsibility
Each component handles one specific UI concern. Components are focused and easy to understand.

### 2. Props-Based Architecture
- **Data flows down** via properties
- **Events flow up** via closures
- No tight coupling to parent views

### 3. Preview-Driven Development
Every component has multiple preview states:
- Normal/default state
- Empty/zero state
- Edge cases (min/max values)
- Different data variations
- Error/warning states

### 4. Size Targets
- Target: <150 lines per component
- 19/21 components meet this target (90%)
- Exception: EditPlayerSheetView (167)

---

## Component Interface Pattern

All components follow this pattern:

```swift
struct ComponentNameView: View {
  // MARK: - Properties
  
  // Input data
  let data: DataType
  
  // Output events
  let onAction: () -> Void
  
  // MARK: - Body
  
  var body: some View {
    // UI implementation
  }
}

// MARK: - Preview

#Preview("State 1") { /* ... */ }
#Preview("State 2") { /* ... */ }
#Preview("State 3") { /* ... */ }
```

---

## Usage Examples

### Basic Component
```swift
SubstitutionButtonView(
  canPerformSubstitution: canPerformSubstitution,
  onSubstitute: performAutomaticSubstitution
)
```

### Component with Multiple Callbacks
```swift
PlayerListSectionView(
  players: players,
  onEdit: { player in editingPlayer = player },
  onDelete: deletePlayers,
  onMove: movePlayers,
  onAdd: { showingAddPlayer = true }
)
```

### Sheet Component
```swift
.sheet(isPresented: $showingAddPlayer) {
  AddPlayerSheetView(
    playerName: $newPlayerName,
    onCancel: { showingAddPlayer = false },
    onAdd: addPlayer
  )
}
```

---

## Statistics

### Size Distribution
- **Under 100 lines**: 11 components (52%)
- **100-150 lines**: 8 components (38%)
- **Over 150 lines**: 2 components (10%)

### Preview Coverage
- **Total Preview States**: 105
- **Average per Component**: 5 preview states
- **Range**: 2-5 preview states

### Impact on Main Views
- **TimerView**: 634 → 368 lines (42% reduction)
- **SettingsView**: 425 → 248 lines (42% reduction)

---

## Adding New Components

When creating a new component:

1. **Choose Directory**: Timer/, Players/, or Settings/
2. **Create File**: `[ComponentName]View.swift`
3. **Add Header Comment**: Purpose, creation date
4. **Implement Component**: Follow the interface pattern
5. **Add Previews**: Minimum 3 preview states
6. **Test Build**: Ensure compilation succeeds
7. **Update Documentation**: Add to COMPONENT_LIBRARY.md

---

## Testing Components

### Preview Testing
All components can be tested in Xcode previews:
- Open component file
- Click "Resume" in preview canvas
- Cycle through preview states
- Verify appearance and layout

### Manual Testing
Test components in simulator:
- Build and run app
- Navigate to relevant screen
- Interact with component
- Verify behavior matches expectations

---

## Dependencies

### Utilities
Components use shared utilities:
- **TimeFormatter**: Time formatting (M:SS, H:MM:SS)

### Models
Components reference SwiftData models:
- **Player**: Player data and status
- **Session**: Session history data
- **AppConfiguration**: App settings

---

## Related Documentation

- **COMPONENT_LIBRARY.md**: Comprehensive component catalog
- **REFACTORING_PRD.md**: Original refactoring plan
- **PROGRESS_LOG.md**: Detailed implementation notes
- **TimerView.swift**: Main timer screen (uses Timer + Player components)
- **SettingsView.swift**: Settings screen (uses Settings components)

---

## Maintenance

### Updating Components
1. Check all usages (grep/find)
2. Update component interface
3. Update all callers
4. Update previews
5. Test thoroughly

### Best Practices
- Keep components under 150 lines
- Add meaningful preview states
- Use descriptive property names
- Document complex logic
- Follow SwiftUI conventions

---

**Status**: All planned components extracted ✅  
**Quality**: All components have previews ✅  
**Documentation**: Complete ✅  

For detailed component specifications, see `COMPONENT_LIBRARY.md`.