# ADR 0019: Running Time measures play time

## Status

Accepted

## Context

A Stint measured its time by wall clock, from `startDate` to `endDate` or now. Pausing the timer never touched Stints, so an Active player's time kept growing while the timer was paused. The growth only showed when something redrew the row, such as a finger held on it (#137). The primary timer lived only in `TimerViewModel`'s memory, so it was lost on relaunch.

The maintainer weighed three fixes: close and reopen every Stint on pause (this breaks the Stint as one continuous span and multiplies records), store each Stint's paused time (every open Stint has to be rewritten on resume), or give each Game a stopwatch that only moves while the timer runs and stamp each Stint with its readings.

## Decision

Each Game has a **Running Time** (GLOSSARY.md): `runningTimeAccumulated` plus the run since `runningSince`. Each Stint records `startRunningTime` and `endRunningTime`, and its duration is `(endRunningTime ?? current Running Time) - startRunningTime`. The primary timer is the current Running Time minus `Game.primaryTimerStart`, the reading at the last Substitution or Reset. `GameManager` is the only code that writes any of these (ADR-0010): it starts and pauses Running Time, stamps Stints as `transition` opens and closes them, and closes every open Stint in `endGame`.

Stints from before `SchemaV4` have no Running Time and are still measured by their dates.

Minimizing the app pauses Running Time at that moment and coming back starts it again from there, so the time away counts. If the app is quit or shut down by iOS in between, it comes back paused, frozen at the moment it was minimized.

## Consequences

- A one-way door: SchemaV4 adds stored attributes, with `SchemaV3` frozen as nested types and a lightweight V3 → V4 stage.
- Play time stays derived from Stints (ADR-0010). Running Time is a recorded fact about the Game, not a cache of something that can be computed.
- The primary timer and Active row times survive a relaunch and leave out pauses.
- If iOS shuts the app down while the coach is in another app, the time away is lost. The app can't tell that apart from a quit.
