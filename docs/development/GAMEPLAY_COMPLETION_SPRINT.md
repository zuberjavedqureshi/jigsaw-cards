# Gameplay Completion Sprint (2026-11-30)

Status: **approved by the product owner 2026-11-30** after all 10 Android device checks passed. The provisional decisions below remain **open** (Q-002 not closed).

## What was added

| Area | Implementation |
|---|---|
| Home | `HomeScreen` (`lib/ui/journey_screens.dart`): Play / Continue / Next level, Locations, Card collection, progress summary |
| Location selection | `WorldSelectScreen`: five locations; locked until the previous location's level 10 is completed (WP-08) |
| Level selection | `LevelSelectScreen`: ten levels with Locked / Play / Continue / Replay, Normal 4×4 or Hard 5×5, "Temporary picture" label |
| Puzzle start | `PuzzleController.play(level)`: resumes a saved board, otherwise starts (first play: deterministic seed; replay: fresh shuffle, WP-09) |
| Completion | Completion card adds the card reward, **Next level**, **Levels** and **Play again** (the original GP-40 reshuffle, key `next_puzzle`) |
| Progression | Completing a level records it at once (before the celebration), unlocking the next level |
| Cards | `lib/progression/cards.dart`: one card per level, awarded on first completion; replays do not award it again (CC-06) |
| Collection | `CollectionScreen`: 50 cards by location; uncollected cards hidden |
| Save / resume | `lib/progression/progress.dart`: one JSON document in `shared_preferences` (`jigsaw_cards.progress.v1`); saved on start, after every move and on completion; invalid data is ignored, never fatal |
| Temporary pictures | `lib/artwork/temporary_artwork.dart`: levels without registered art use a code-drawn picture labelled **TEMPORARY PICTURE** in the image, its title and the level card. The artwork registry is unchanged |

Gameplay (picture swap, connected groups, snapping, praise, intro, celebration, enlarged board) is unchanged.

## Provisional decisions (need product-owner confirmation)

1. **Every level is a designated card puzzle** (Q-002 is open). PRD CC-03 guarantees a card only for designated puzzles.
2. **Rarity:** Normal → Common, Hard → Rare, level 10 → Epic.
3. **Location names** remain the working names (Sunny Meadows, …). "Wanderwick" (approved for location 1) is not yet shown in the app.
4. **No raster pictures are registered for levels** (W4-R3 D5 and W4-R5 remain on hold); the four approved W4-R2 candidates stay in the preview flavor only.

## Not included

Coins (RW-01), character reveal (MC-02), collections/themes, location taglines, settings, sound.

## New dependency

`shared_preferences` (local key-value storage; required for saved progress).
