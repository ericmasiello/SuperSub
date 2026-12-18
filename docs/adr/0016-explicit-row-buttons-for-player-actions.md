---
status: superseded by ADR-0017
---

# Explicit row buttons, not gestures, open the player actions sheet

> Superseded by [ADR 0017](./0017-swipe-actions-for-player-rows-outside-edit-mode.md): the rows are only in edit mode during Reorder mode, so swipe actions work again, and the "More" button and player actions sheet are gone.

Player rows on the Timer screen open the player actions sheet with a dedicated "More" (`ellipsis.circle`) button, and Bench rows activate a player with a separate "+" button (commit `5dcc855`). The Active and Bench rows sit in a `List` held permanently in edit mode for drag-to-reorder, and edit mode swallows both `.swipeActions` and `.onLongPressGesture`, so neither gesture can open the sheet reliably.

Supersedes [ADR 0002](./0002-swipe-actions-for-player-row-actions.md).

## Considered Options

1. **Button wrapper around the whole row**: the outer button intercepted taps meant for the row's own controls (the Bench row's activate button).
2. **Long-press** (commit `cee7713`): fought `List`'s drag-to-reorder recognizer and fired inconsistently.
3. **Swipe actions** (commit `f638470`): don't fire while the `List` is in edit mode.
4. **Explicit buttons inside the row** (current): plain sibling buttons, no wrapper, so nothing intercepts and nothing depends on edit mode.

Before swapping these buttons for a gesture, check whether the rows are still in permanent edit mode. If they are, the gesture will hit one of the bugs above.
