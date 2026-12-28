# Sound effect masters (W5-P7)

The untouched ElevenLabs MP3 masters, with their `SFX_MANIFEST.tsv` (take,
generation ID, prompt, SHA-256) and `PROVENANCE.md`, exactly as delivered.
They are not bundled in the app.

`tool/process_sfx.py` builds the bundled sounds in `app/assets/sounds/` from
them. For each master, it:

- checks its SHA-256 against the manifest;
- converts it to mono;
- trims the leading silence to under 2 ms;
- trims the tail with a noise-aware fade-out;
- caps its length;
- levels its loudness, with board sounds quieter than rewards and no clipping;
- encodes it as OGG Vorbis, bit-exact, so a rerun gives the same bytes.

It also writes `PROCESSED.tsv` with each result's length, peak, loudness,
size and SHA-256. To rebuild, from the repository root:

    python3 tool/process_sfx.py

The W5-P2 sounds in `app/assets/sfx/` stay in the repository, unchanged,
but are no longer used or bundled.
