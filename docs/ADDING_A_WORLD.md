# Adding a world

How to give a world its content (or add a new world), following how
Wanderwick (internal key `sunnyMeadows`) was done. Since W6-P1, worlds and
levels are **data**. A world's levels, pictures, card names, seeds,
colours and unlock goal live in one definition file in `app/lib/worlds/`.
The game reads them only from there.

Adding World 2 takes:
- its artwork;
- its provenance records;
- its manifest lines;
- one definition file;
- one line in `app/pubspec.yaml` so its pictures are bundled.

No game code changes. (W6-P3: since then, the last level of a location
always leads to its completion screen, which shows the next location's
real state, so opening a second playable world needs no code either.)

> **Never change a released world's key, or its levels' keys or order.**
> Saved progress stores them (`completed`, `cards`, `inProgress`, `best`,
> `lastPlayed`, `unlockedWorlds`). Display names can change freely: that is
> how `sunnyMeadows` became "Wanderwick".

## 0. Where things are

| What | Where | In Git? |
| --- | --- | --- |
| Master PNGs (native resolution, with C2PA) | External permanent storage with backups (Q-030) | No |
| Master provenance (prompt, tool, date, decisions) | `artwork_<round>/<level>/provenance/*.md` | Yes |
| Production WebP (bundled) | `app/assets/artwork/<worldKey>/<worldKey>-NN.webp` | Yes |
| Production provenance, one per WebP | `artwork/provenance/<worldKey>-NN.md` | Yes |
| SHA-256 manifest (WebPs and masters) | `artwork/MANIFEST.sha256` | Yes |
| World definition | `app/lib/worlds/<world_key>.dart` | Yes |
| List of worlds | `app/lib/worlds/worlds.dart` | Yes |

## 1. Masters and their provenance

1. Generate or commission ten square pictures, one per level, following
   `docs/product/ARTWORK_GUIDELINES.md`. Each one must be readable as a
   4×4 (Normal) or 5×5 (Hard) puzzle.
2. Keep every master PNG **unmodified**: native resolution, with its C2PA
   credentials. Never edit a master in place. A retouch is a new master
   with its own record.
3. Write a master provenance record for each one, as in
   `artwork_w4r4/l02_coral_reef_guardian/provenance/`. Record facts only;
   anything not confirmed is written as **unknown**. Include:
   - the title;
   - the tool and model;
   - the date;
   - the verbatim prompt;
   - the generation ID, if known;
   - any edits;
   - the master's SHA-256 (`sha256sum master.png`);
   - the approval status.
4. Store the masters **outside Git**, in the external permanent storage
   with backups (Q-030; Wanderwick's are in the Google Drive archive with
   its `MANIFEST.tsv`). They are about 3.4 MB each. A container, `/tmp`
   or a scratchpad is never permanent storage. Add the folder that holds
   them locally to `.gitignore`, like `artwork_w4r4/`.

## 2. Production WebP

Convert each **approved** master with the same tool and settings as
Wanderwick:
- WebP, lossy, quality 90, method 6;
- RGB, native size;
- no resizing, cropping or upscaling.

```sh
python3 -I tool/convert_artwork.py <master.png> \
  app/assets/artwork/<worldKey>/<worldKey>-NN.webp
```

(It needs Pillow.) It prints the pixel size, quality, byte size and
SHA-256.

**Approved retouch** (only when the product owner approves one): never
edit the master. Paint the flaw out into a new working PNG, then convert
that PNG instead of the master:

```sh
python3 -I tool/paint_out.py <master.png> <work.png> <x0> <y0> <x1> <y1>
```

This fills the box `x0 ≤ x < x1, y0 ≤ y < y1` from its surrounding
pixels, and is deterministic. Record the command, the box and the working
PNG's SHA-256 in both provenance records. Enchanted Forest levels 2 and 3
are the examples: a stray grid label "1", box `3 2 16 18`. Name each file after its level key (`<worldKey>-01.webp` …
`-10.webp`). A file must stay under 800,000 bytes (`tool/check_artwork.sh`).
Wanderwick's are 1254 × 1254 and 0.5–0.7 MB.

## 3. Production provenance records

For each WebP, write `artwork/provenance/<worldKey>-NN.md`, as in
`artwork/provenance/sunnyMeadows-02.md`, with:
- `asset_id`, level and title;
- the bundled file;
- `webp_sha256` and `webp_bytes`;
- the format;
- the master, its SHA-256 and its provenance;
- edits;
- status.

The record **must contain the WebP's SHA-256**: both checks look for it.

## 4. The manifest

Add one line per WebP **and** one per master to
`artwork/MANIFEST.sha256`, in the `sha256sum` format (hash, two spaces,
path relative to the repository root):

```sh
sha256sum app/assets/artwork/<worldKey>/*.webp >> artwork/MANIFEST.sha256
sha256sum <local master paths> >> artwork/MANIFEST.sha256
```

The master lines let the external copies be verified later. Validation
checks only the WebP lines, since masters are not in Git.

## 5. The definition file

Write `app/lib/worlds/<world_key>.dart`, using
`app/lib/worlds/sunny_meadows.dart` as the model. If the world is already
listed as coming soon (Enchanted Forest, Fantasy Kingdom, Ocean Kingdom,
Sky Kingdom), **replace** its `WorldDefinition.comingSoon(…)` with a full
`WorldDefinition(…)`, keeping the same `key` and `order`:

```dart
const enchantedForestWorld = WorldDefinition(
  key: 'enchantedForest',          // never change once released
  name: 'Enchanted Forest',        // display name
  order: 2,                        // 1, 2, 3, … play order
  firstPlaySeedBase: 2000,         // seeds of its temporary pictures
  tagline: null,                   // or a short approved line for Home
  theme: WorldTheme(accent: 0xFF7BC67E), // or WorldTheme() for album gold
  backdropLevel: 10,               // picture behind its menus
  starsToUnlockNextWorld: 24,      // of 30, plus its level 10
  levels: [
    LevelDefinition(
      key: 'enchantedForest-01',   // <world key>-NN, in order
      difficulty: PuzzleDifficulty.normal,
      firstPlaySeed: 2000,         // unique across all worlds
      artwork: ArtworkDefinition(
        asset: 'assets/artwork/enchantedForest/enchantedForest-01.webp',
        pixelSize: 1254,
      ),
      cardName: 'Mossy Bridge',
      // cardRarity: leave unset until Q-002 is decided
    ),
    // … exactly ten levels; level 10 is always Hard
  ],
);
```

The fields:
- **Hard levels:** use the approved distribution, which the coming-soon
  definitions already hold in `plannedHardLevels`. Enchanted Forest's is
  3, 5, 8 and 10.
- **Seeds:** keep the planned `firstPlaySeedBase + n − 1`: Enchanted Forest
  uses 2000–2009. The validation enforces any valid seed that no other
  level uses; the planned numbers keep the convention.
- **Card name:** the picture's approved title. The card and the picture
  share it.
- **Card rarity:** stays unset while Q-002 is open. The game then applies
  its provisional rule.
- **Thumbnails:** nothing to add. They are the same file, decoded small.

A **brand-new** world (one not yet listed):
- write its file;
- add it to `worldDefinitions` in `app/lib/worlds/worlds.dart`;
- give it the next `order`.

A world can be listed first as coming soon, with only a name and order:

```dart
const meadowIslesWorld = WorldDefinition.comingSoon(
  key: 'meadowIsles',
  name: 'Meadow Isles',
  order: 6,
);
```

Coming-soon worlds must come after every world with content. Their page in
Home's world carousel (W6-P4) shows "Coming soon", including once the previous
world's unlock goal is reached.

Last, bundle the pictures. Add the folder under `flutter: assets:` in
`app/pubspec.yaml`, next to `- assets/artwork/sunnyMeadows/`. Asset folders
are not recursive.

## 6. Run the validation

```sh
tool/check_worlds.sh     # the world definitions (needs flutter on PATH)
tool/check_artwork.sh    # every bundled picture: size, budget, provenance
```

`check_worlds.sh` prints `OK: N world definition(s) valid`, or every
problem with the world or level it concerns, then exits 1. It checks:
- unique world keys and names, and unique level keys;
- level keys that match their world and position;
- exactly ten levels per world, with level 10 Hard;
- for each picture:
  - it exists;
  - it is a WebP of the declared pixel size;
  - it is under the size limit;
  - it is listed with the same SHA-256 in `artwork/MANIFEST.sha256`;
  - it has a provenance record containing that hash;
- its folder bundled in `pubspec.yaml`;
- valid, unique first-play seeds, with no collisions with any coming-soon
  world's planned seeds;
- world orders 1, 2, 3, … with coming-soon worlds last;
- unlock goal (1–30), backdrop level (1–10) and an opaque accent colour;
- card rarity unset (Q-002).

The same check is the first test in
`app/test/w6p1_world_definitions_test.dart`, so `flutter test` runs it too.

## 7. Testing

1. Run, from `app/`:
   - `flutter analyze`;
   - `dart format --output=none --set-exit-if-changed lib test`;
   - `flutter test`.
2. Expect some tests to change on purpose:
   - `world_level_test.dart` and the coming-soon tests describe which
     worlds are playable;
   - the Cards screen's total stays 50, but a world with content shows its
     own album.
3. **Wanderwick must not change.** `test/w6p1_equivalence_test.dart`
   compares every Wanderwick level with
   `test/fixtures/worlds_before_w6p1.json`. That covers:
   - keys and order;
   - first-play seeds and boards, and star targets;
   - card names;
   - artwork paths and thumbnails;
   - the unlock rule;
   - the save fixtures.

   It also checks the planned levels of the other worlds. When you give a
   coming-soon world content, its entries in that file change, because its
   levels now have pictures and card names. Regenerate only that world's
   part, by running `worldSnapshot()` from `test/support/world_snapshot.dart`
   and replacing its entries, and check in review that **no
   `sunnyMeadows` entry changed**.
4. Build the APK and test on a device:
   - swipe to the new world on Home and play its levels (tap its album
     for the level list);
   - check the album, the card names and the pictures;
   - check its carousel page while locked (goal) and once open;
   - check that an existing save still opens where it left off.
5. Commit the WebPs, provenance records, manifest lines, the definition
   and the `pubspec.yaml` line together. Never commit the masters.
