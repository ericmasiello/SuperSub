# Swipe actions on player rows, with edit mode only in Reorder mode

Active and Bench rows on the Timer screen take their actions from a trailing `.swipeActions` (#41). Active rows offer "Out" (mark Temporarily Out, also the full swipe) and "Sub Out" (open the Manual Substitution sheet with that player going out); Bench rows offer "Out". The Bench row's "+" Activate button and the Temporarily Out row's "Return to Bench" button stay. Tapping a row does nothing. The "More" (`ellipsis.circle`) button and the player actions sheet are gone.

Swipe actions work again because the rows are no longer in permanent edit mode. The whole Timer screen is one `List`, out of edit mode unless the coach turns on Reorder mode from the toolbar. Outside it, a long press on an Active or Bench row picks it up to reorder (`.onMove` without edit mode) and a flick only scrolls. In Reorder mode the drag handles show and, since edit mode blocks them, swipe actions are off.

Supersedes [ADR 0016](./0016-explicit-row-buttons-for-player-actions.md).

## Considered Options

1. **Drag handles always on, "More" button** (ADR-0016): flicks to scroll often grabbed a handle and dragged a row instead, and the "More" button was clutter.
2. **Long-press to drag only**: no way to see that rows can be reordered.
3. **Reorder mode only**: a long press does nothing until the coach finds the toolbar button.
4. **Long-press to drag plus a Reorder mode, swipe actions** (current, prototype variant D with row actions Y).

## Consequences

Changing an Active player's Position mid-Stint, and choosing a Position when activating with "+", were only possible from the player actions sheet, and went with it. The Manual Substitution sheet still offers a Position for the player coming in.

If a change puts the rows back into permanent edit mode, swipe actions stop firing (ADR-0016's reason) and long-press dragging gives way to the handles.
