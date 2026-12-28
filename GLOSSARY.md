# SubTimer

A single-purpose iOS app that helps a coach run fair player rotations during a practice or game: it times how long each player has been playing, tells the coach who to substitute next, and mirrors that state on the lock screen / Dynamic Island while the timer runs.

## Language

### Product identity

**SubTimer**:
The Xcode project, app target, and product name.
_Avoid_: Super Sub, SuperSub (see below — same product, different names in different places)

**Super Sub**:
The in-app display name shown as the navigation title on the Timer screen. Same product as SubTimer and SuperSub, just a different name at a different layer — don't treat it as a separate feature or mode.

**ActiveBench**:
The name of the WidgetKit extension target/bundle that hosts the Live Activity and Dynamic Island UI. Distinct from the `OrderManager` records described below, despite the similar name.

### Team & roster

**Team**:
A group of players a coach manages together for a sport and season — e.g. a Spring soccer team or a Winter basketball team. Has its own default Preferred Play Time and Active Players Count, which an individual Game can override for that occasion.

**Current Team**:
The Team whose Roster, defaults, and Game the app is currently showing. Chosen per device.

**Roster**:
The set of players currently on a Team. A Player can be on more than one Team's Roster at once — e.g. the same child playing on both a soccer Team in spring and a basketball Team in winter, with a different Preferred Position on each.

**Preferred Position**:
A player's typical or suggested position on a given Team's Roster (e.g. center fielder, shooting guard). A default, not a requirement — youth sports coaches are often not strict about position, and a player may play a different position from one Stint to the next within the same Game. _Avoid_: assigned position (implies more rigidity than this app enforces)

**Ad-hoc Player**:
A player who takes part in a single Game without being on that Game's Team's Roster — e.g. an extra kid who joins a practice for fun. Participates fully in that Game's rotation like anyone else, just for that one occasion.

### Player status

**Player**:
A person tracked by the app, independent of any particular Team. Has a name. Everything else about them — which Team(s) they're on, their Preferred Position on each, their play time and status during a given Game — is tracked per-Team or per-Game, not on the Player directly.

**Active**:
A player's status during a Game meaning they're currently on the field/court and their play clock is counting toward the Preferred Play Time. The Active players are also ordered: the one at the top is Next Out. A player who comes in joins the bottom.
_Avoid_: on field, playing, starting

**Bench** / **Benched**:
A player's status during a Game, and the group of players, waiting to substitute in. Ordered — a player's position in the Bench determines when they come in.
_Avoid_: queue, reserves, subs pool (the original PRD used "queue"; the app and code say "Bench")

**Temporarily Out**:
A player's status during a Game for a player pulled from rotation for a short absence (injury, bathroom break, etc.) without losing their place. Returns to the Bench, never directly back to Active.
_Avoid_: injured, inactive, unavailable

**Next Up**:
The Benched player at the front of the Bench order — the one an Automatic Substitution brings in next.

**Next Out**:
The Active player at the top of the Active order — the one an Automatic Substitution takes out next. The coach changes who it is by reordering the Active players.

**Reorder mode**:
The Timer screen's mode, turned on and off by its "Reorder"/"Done" toolbar button, in which drag handles show on the Active and Bench rows and swipe actions are off. Outside it, a long press still picks up a row to reorder it within its section.

### Game & configuration

**Game**:
One complete timed occasion — a practice, game, or scrimmage — from the first timer start until the occasion is cleared ("Clear Current Session", which ends it and every open Stint). Resetting the timer doesn't end it. Belongs to one Team. Records its duration (the Running Time the timer ran), Substitution count, and its own Preferred Play Time / Active Players Count (defaulted from its Team, but can be overridden for that occasion — e.g. a scrimmage with fewer players for shorter Stints). _Note_: called "Session" in earlier versions of this app. Renamed to "Game" because that's closer to how coaches actually talk about it, even though the same record also covers practices and scrimmages.

**Primary timer**:
The Timer screen's large clock (captioned "Elapsed Time" in the app and "Current Play Time" in the Live Activity): the Running Time since the last Substitution or Reset. Its play/pause button starts and pauses Running Time; its "Reset" button zeroes it and pauses Running Time.

**Running Time**:
A Game's hidden stopwatch: it starts and pauses with the primary timer and is never zeroed. Stint time and the primary timer (time since the last Substitution or Reset) are both measured in it, so neither moves while the timer is paused. It keeps running while the app is minimized or locked; if the app is quit or shut down by iOS, it comes back paused at the moment the app was minimized.
_Avoid_: game clock (the app has no periods or game length)

**Stint**:
One continuous span of a player being Active during a Game — from when they sub in until they sub out (or the Game ends). Tracks how long that span lasted, measured in Running Time so time the timer spent paused doesn't count, and which Preferred Position (if any) the player was covering during it. A player's total play time for a Game is the sum of their Stints; the position played can differ from one Stint to the next. _Avoid_: shift (hockey-specific jargon; also already avoided above for a different concept — see Preferred Play Time)

**Preferred Play Time**:
The configured target duration an Active player should play before substituting out (default 3:00). Each Team has a default; a given Game can use a different value for that occasion. Exceeding it puts that player's clock into Overtime.
_Avoid_: target time, shift length, rotation time

**Active Players Count**:
The configured number of spots that are simultaneously Active in a Game (default 4). Each Team has a default; a given Game can override it. Must be less than or equal to the number of players participating in that Game (Roster players and Ad-hoc Players combined). Lowering it below the number of players currently Active doesn't bench anyone; it only blocks further activations until the Active count drops.
_Avoid_: active spots, active count

**Overtime**:
The state where an Active player's current play duration has exceeded the Preferred Play Time. Rendered in red both in-app and in the Live Activity. Each Active row goes into Overtime on its own Stint; the primary timer, in the app's header and in the Live Activity, goes into Overtime when its own reading passes the Preferred Play Time, so its colour always matches the number it shows.

### Substitution

**Substitution**:
Swapping one Active player out for one Benched player in: the outgoing player's Stint ends and its duration is added to their total for the Game, and they move to the back of the Bench; the incoming player becomes Active with a new Stint starting at zero.

**Automatic Substitution**:
A Substitution triggered by the primary Substitute button. Always swaps the Active player at the top of the Active order for the player Next Up on the Bench — no player selection required.
_Avoid_: auto-sub, quick sub

**Manual Substitution**:
A Substitution where the coach explicitly picks both the outgoing Active player and the incoming Benched player, by swiping an Active row's "Sub Out" action and choosing the incoming player in the manual Substitution sheet.

**Swap Recommendation**:
The suggested next Substitution pairing (who's coming out, who's coming in) surfaced in the Live Activity / Dynamic Island as "SubOut → SubIn". The expanded Dynamic Island captions it "Next Sub", and VoiceOver reads it starting with "Next Sub"; that's a caption for this concept, not a separate term.

### Live Activity

**Live Activity**:
The iOS ActivityKit lock-screen and Dynamic Island surface, hosted by the ActiveBench widget extension, that mirrors the running timer, the Active/Bench counts, and the current Swap Recommendation while a Game's timer is running.

### Developer tools

**Developer Build**:
An install from Xcode or TestFlight, as reported by StoreKit's `AppTransaction` environment (`.xcode` or `.sandbox`). Only a Developer Build shows the Developer section in Settings; an App Store build never does, and neither does one whose `AppTransaction` can't be read or verified. _Avoid_: debug build (TestFlight builds are Release builds and still count)

**Sample Players**:
The fixed list of made-up Players that the Developer section's Add Sample Players puts on the Current Team's Roster, so a fresh Developer Build has something to scroll, reorder and substitute. Some have a Preferred Position and some don't.
