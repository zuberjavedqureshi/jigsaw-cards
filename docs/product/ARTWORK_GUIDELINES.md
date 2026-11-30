# Artwork Guidelines

> Status: **approved 2026-11-28** (W4-R1; **AI-first sourcing, native resolution and WebP q90 approved in W4-R2**, 2026-11-28). It details PRD VI-01, VI-02, VI-04, VI-07 and VI-10 to VI-13. Confirmed in §4: the 40 MB ceiling for all 50 images, the `app/assets/` location, provenance outside the bundle, native resolution with no upscaling, and WebP q90 as the initial production candidate. The 800 KB per-image limit remains proposed. This document is product and process guidance, not legal advice.

## 1. Visual direction (VI-01, VI-02, VI-04)

Jigsaw Cards pictures are **realistic photographs** or **semi-realistic illustrations**. Both styles can appear in the same location.

| | Realistic photography | Semi-realistic illustration |
| --- | --- | --- |
| Look | Natural textures, realistic light and shadow, rich colour, depth | Polished, detailed artwork with realistic textures, light and depth; artistic personality |
| Avoid | Shallow depth of field that blurs large areas; flat, empty skies or walls; visible logos, plates or signage | Flat cartoon shapes; thick outlines; childish proportions; the shared "storybook kit" look of the W4 experiment |

**A location is a chapter, not a subject.** A location's identity comes from its name, tagline and presentation (VI-04). Its ten pictures mix subjects freely: machinery, flowers, food, animals, birds, vehicles, buildings, landscapes, everyday objects. Within a location:

- No two consecutive levels share a main subject, dominant colour family or composition type (for example two top-down flat-lays, or two wide landscapes with a horizon).
- Photographs and illustrations are mixed, but there is no fixed alternation.
- A main subject used in one location is not repeated in another unless the product owner decides otherwise.

**Other surfaces (VI-13).** The mascot is a polished 3D or semi-realistic character. Collectible cards use a premium illustrated presentation. Consistency comes from shared UI presentation and quality standards, not from forcing every puzzle picture into one style.

## 2. Sourcing policy (VI-07)

**AI-first (approved 2026-11-28, W4-R2).** The primary source is **AI-generated images**: photographic-style images and semi-realistic illustrations. The current tool is **OpenAI image generation in ChatGPT**, used under OpenAI's individual Terms of Use (§2a). Licensed or commissioned photography and commissioned illustration are **secondary** routes for subjects that AI can't deliver well. Every route must meet the table below.

Only these sources are allowed for **production** pictures:

| Source | Allowed when | Ownership | Key checks |
| --- | --- | --- | --- |
| **Licensed stock photography** | The licence explicitly permits use inside a commercially distributed mobile game (in-app display, worldwide, for the expected install volume) | Licence only, usually non-exclusive | Exact licence tier and its limits (print-run or impression caps, "template" or "product for resale" restrictions, redistribution of the file); editorial-only images excluded; model and property releases where people, private property or artworks appear |
| **Commissioned photography** | A written agreement assigns copyright or grants an exclusive, perpetual, worldwide licence for the game and its marketing | Owned or exclusively licensed | Signed agreement; releases for people and private property; no third-party brands |
| **AI-assisted illustration** | The provider's **current** terms permit commercial use of outputs in a distributed product, for the account and plan actually used | Varies by provider and jurisdiction: purely generated images may have weak or no copyright protection | Terms checked and dated at the time of generation; no prompts naming living artists, brands, characters or franchises; output checked for logos, text and lookalike characters; generation records kept; meaningful human editing recommended (it also strengthens the work's originality) |
| **Commissioned illustration** | A written agreement assigns copyright (work for hire or assignment) or grants an exclusive, perpetual, worldwide licence | Owned or exclusively licensed | Signed agreement; the artist confirms the work is original and states whether AI tools were used |

**Never used:** images taken from websites, search results or social media without a verified licence; "free" images whose licence does not clearly cover in-app use in a commercial game, or which forbid redistributing the file inside an app; images showing recognisable brands, logos, trademarks, number plates, copyrighted characters or identifiable people without releases; any image whose rights are unclear.

**Placeholder art.** Code-drawn pictures (Sunny Castle, the W4 Sunny Meadows experiment) are prototype or placeholder art. They are labelled as such in code and documents and are never presented as production art. Sunny Castle stays as the temporary level-1 placeholder until replacement artwork is approved (Q-027).

**Source selection.** AI-first via OpenAI image generation in ChatGPT (Q-024, updated 2026-11-28). No stock agency, subscription or paid licence is selected or bought. One would be chosen only if a secondary route is needed.

### 2a. OpenAI individual Terms of Use: what they give and what they don't

The applicable terms are the **OpenAI Terms of Use for individuals**: the rest-of-world version, <https://openai.com/policies/row-terms-of-use/>. A separate EU version covers consumers in the EEA, Switzerland and the UK, and the business **Services Agreement** covers ChatGPT Business, Enterprise and the API. They were checked on 2026-11-28 through search excerpts of OpenAI's own pages, because this environment can't load them directly. The effective date of the version in force wasn't visible, so **re-read the live page before release** and record its date.

| Question | What the terms and OpenAI's pages say | What it means for us |
| --- | --- | --- |
| **Commercial use** | "As between you and OpenAI, and to the extent permitted by applicable law, you (a) retain your ownership rights in Input and (b) own the Output", and OpenAI assigns to you its rights in Output. OpenAI's help centre says this applies on free and paid plans, including selling and merchandising, subject to the Terms and Content Policy | **Permitted.** OpenAI claims no rights that would stop us using the images in a commercial game |
| **Exclusivity** | "Output may not be unique and other users may receive similar output… Our assignment above does not extend to other users' output or any Third Party Output" | **Not exclusive.** Others may hold similar images, and we can't stop them using theirs |
| **Copyright protection** | OpenAI assigns only the rights it has "if any". The US Copyright Office (January 2025) found that prompts alone don't make the user an author | **Weak or no copyright** in unedited images, so competitors may copy them. Meaningful human edits or arrangement can be protected |
| **Infringement risk** | Using Output is at the user's own risk. Individuals get **no IP indemnity** from OpenAI; the Services Agreement's indemnity is for business customers and excludes modified or combined Output. Under the individual terms, a business or organisation using the services indemnifies OpenAI | **We carry the risk** if an image resembles protected work. Mitigations: no prompts naming artists, brands, characters or franchises; visual review for logos, text and lookalikes (§5); C2PA credentials kept |
| **Disclosure** | Prohibited: to "represent that Output was human-generated when it was not". ChatGPT images carry C2PA metadata and an invisible watermark (SynthID), which "do not replace visible labels… that may be required" | Never call AI images photographs or human art. Keep the C2PA credentials. Check whether store or regional rules require a visible AI label before release |
| **Liability** | Liability is capped at the greater of the amount paid in the previous 12 months or US$100 | No meaningful recourse against OpenAI |

Sources: [OpenAI Terms of Use](https://openai.com/policies/row-terms-of-use/) · [OpenAI Services Agreement](https://openai.com/policies/services-agreement/) · [EU terms](https://openai.com/policies/dec-2024-eu-terms/) · [What is ChatGPT? (help centre)](https://help.openai.com/en/articles/6783457-what-is-chatgpt) · [Provenance signals in OpenAI-generated content](https://help.openai.com/en/articles/8912793-c2pa-in-chatgpt-images) · [US Copyright Office AI report, part 2](https://www.copyright.gov/newsnet/2025/1060.html)

**Escalation.** Any material legal uncertainty, such as a licence clause that is unclear for app embedding or a provider's terms that changed, is recorded in the provenance record and raised with the product owner. Until it is resolved, the asset is not used.

## 3. Provenance record

One record per production asset, created **before** the asset is integrated and kept for the life of the product. Records are stored in the repository at `artwork/provenance/<asset-id>.md` (proposed location, outside the app bundle so it is never shipped). Purchase receipts, invoices and signed agreements may contain personal or billing data. They are therefore stored in the product owner's own document storage, and the record only references them.

```
asset_id:            proto-01-fishing-harbour         # stable ID, also the filename stem
filename:            proto-01-fishing-harbour.webp
level:               <location key>-<level number>  (or "prototype")
main_subject:        Fishing harbour with boats, nets and buoys
style:               photograph | semi-realistic illustration
production_method:   licensed stock | commissioned photo | AI-assisted illustration | commissioned illustration
source_or_provider:  <stock agency / photographer / AI provider / illustrator>
source_reference:    <asset number or URL at the provider; order or job ID>
creator:             <author, where applicable>
licence:             <licence name, tier and version; or provider terms version>
terms_checked_on:    YYYY-MM-DD
commercial_use:      yes | no | unclear  (unclear => do not use)
in_app_embedding:    permitted | not permitted | unclear
attribution:         none required | required: "<exact text>" (and where it is shown)
evidence:            <reference to receipt, licence certificate or agreement in owner storage>
releases:            model: n/a | on file | missing;  property: n/a | on file | missing
restrictions:        <caps, territories, editorial-only, no-resale-as-file, etc.>
ai_records:          provider, model/version, date, prompts, seeds, source images (if any)
edits:               <crop, retouch, paint-over, colour work; by whom>
master_file:         <location of the full-resolution master>
quality_review:      passed | failed  (reviewer, date, link to §5 checklist)
notes:               <open questions, legal flags>
```

## 4. Image technical requirements

These limits are **proposed**, derived from the current architecture:

| Item | Proposed requirement | Rationale |
| --- | --- | --- |
| Aspect ratio | **1:1 square** | Every board is square (4×4 and 5×5, square tiles). The current picture interface already uses a 1024 × 1024 source size, and the board keeps the picture's aspect ratio (GP-35), so a square picture uses the board fully |
| Shipped resolution | **[Confirmed, W4-R2] native generated resolution, currently 1254 × 1254 px; no artificial upscaling** *(was: 2048 × 2048 px, proposed)* | The board frame is at most 560 dp wide (`PlayAreaLayout.maxFrameWidth`). On phones the board is about 266–345 dp, roughly 690–1,205 physical px, so 1254 px is shown at or below native size; tiles are 314 px (4×4) and about 251 px (5×5) in the source. A large tablet (about 1,450 px) sees about a 1.16× upscale. ChatGPT's output is 1254 px, so 2048 px would mean upscaling, which adds file size but no detail |
| Master files | **[Confirmed, W4-R2]** the native output PNG with its C2PA credentials, kept outside the app *(was: ≥ 3000 px)* | Upscaling adds file size but no real detail. Measured in W4-R2: 1254 px is shown at or below native size on phones; large tablets see about 1.16× |
| Format | **[Confirmed, W4-R2] WebP quality 90** as the initial production candidate, subject to final device testing; lossy; no alpha channel *(was: quality 80–85)* | Supported natively by Flutter's image decoder on Android, with no new dependency. It is much smaller than PNG for photographic content. Quality is chosen per image by inspecting the result at 5×5 tile size |
| File size | Maximum **800 KB** per picture **[Proposed, subject to measurement]**. Measured at 1254 px: q90 544–668 KB, q82 383–499 KB, lossless 2.4–2.8 MB | Four W4-R2 candidates measured 2026-11-28. Fifty pictures at the q90 average (about 621 KB) come to about 31 MB, within the 40 MB ceiling |
| App-size budget | **[Confirmed 2026-11-28, Q-025]** a **ceiling of 40 MB for all 50 bundled puzzle images combined** (five locations × ten levels), subject to actual asset-size measurements. The 800 KB per-image limit above stays **[Proposed]** until measured. When to adopt Play Asset Delivery is a separate open question (Q-028) | Baseline measured 2026-11-28: the release arm64 APK is **15.5 MB** without bitmap artwork. Fifty pictures at the 500 KB average add about 25 MB, so the download would be about 40 MB. That is well within Google Play's limits, but install size affects conversion; the feasibility review flags it as risk R-08 |
| Colour | sRGB, 8-bit | Consistent on Android displays |
| Decoding | Decoded once per puzzle, asynchronously, **before** the introduction starts, at native size; never on the gesture path; released when the puzzle is left | 1254² × 4 bytes ≈ 6.3 MB decoded (about 8.4 MB with mipmaps), within the feasibility review's estimate of about 8 MB for one puzzle texture. Details: [W4-R3 plan](../development/W4-R3_RASTER_ARTWORK_PLAN.md) |
| Composition safety | Meaningful detail up to every edge; no essential subject part within about 2% of an edge; no text, visible watermarks, signatures or frames (invisible provenance watermarks and C2PA credentials are kept) | Tiles are cut exactly on the grid and nothing is cropped at runtime. Edge and corner tiles are the hardest to place when they carry little detail |
| Storage in the app | **[Confirmed 2026-11-28]** `app/assets/artwork/<location-key>/<asset-id>.webp`, declared in `app/pubspec.yaml` | Flutter asset paths are relative to the package, so production images live inside the `app` package. The repository's top-level `assets/` placeholder folders are not used for production puzzle images |
| Provenance | **[Confirmed 2026-11-28]** outside the app bundle: `artwork/provenance/<asset-id>.md` (§3) | Records stay reviewable and versioned without increasing the app size |

## 5. Artwork quality checklist

A picture is integrated only when every item passes. The reviewer records the result in the provenance record.

| # | Check | How to review | Fails when |
| --- | --- | --- | --- |
| 1 | Clear, recognisable main subject | View the whole picture at phone size (about 7 cm wide) | The subject is unclear at a glance or too small to recognise |
| 2 | Distinct visual regions | Overlay the 4×4 and 5×5 grids | Several tiles show the same colour and texture with nothing to tell them apart |
| 3 | Attractive colour composition | Whole picture and the location contact sheet | Muddy or washed-out colour; a palette too close to the previous or next level |
| 4 | Sufficient texture and detail | Inspect single 5×5 tiles at 100% | Tiles are smooth, soft or noisy without readable detail |
| 5 | No large empty or monotonous areas | Grid overlay | Any area of two or more adjacent 5×5 tiles is plain sky, water, wall or shadow |
| 6 | Interesting content near the edges | Check the 16 outer tiles of 5×5 | Corner or edge tiles are empty or very similar to each other |
| 7 | No excessive background blur | Inspect background tiles | Bokeh or depth-of-field blur makes tiles nearly identical |
| 8 | No repeated composition | Compare with all other levels on the contact sheet | The same layout, viewpoint or scene type appears on another level, especially consecutive ones |
| 9 | Suitable difficulty for 4×4 and 5×5 | Play both sizes on a device | Too easy (a few huge distinct blocks) or frustrating (many indistinguishable tiles) |
| 10 | High quality on a mobile screen | Device check in light and dark rooms | Artefacts, compression banding, oversharpening, AI glitches (hands, text, warped geometry) |

Additional checks: no logos, brands, text, watermarks or identifiable people without releases; the provenance record is complete and rights are clear.

**Automated support.** The existing tile-distinctness test (8×8 mean-colour thumbnails per tile; mean absolute difference above 8 between every pair; brightness checks) is run on every picture at 4×4 and 5×5. Passing it is necessary but **not sufficient**: the W4 experiment passed it while still looking repetitive. Human review on the contact sheet and real gameplay on an Android device are required.

## 6. Approved W4-R2 prototype candidates

Approved by the product owner on 2026-11-28 as **prototype candidates**. They are **not registered** as gameplay assets and are not bundled in the app. Files, previews and full provenance records are in `artwork_prototype/final_candidates/` on branch `feature/w4-r2-artwork-prototype`.

| Candidate | Source file (native PNG) | SHA-256 | C2PA instance ID | C2PA manifest | Generated (C2PA, UTC) | Generator (C2PA) |
| --- | --- | --- | --- | --- | --- | --- |
| Fishing Harbour | `01_fishing_harbour.png`, 1254 × 1254 | `7f3d22a963e678d1181098d0f4bff473198ef3f7b1ec5b8396d7106e1c2661c3` | `xmp:iid:1cc8a861-dfcf-412d-a3d8-8901b859205e` | `urn:c2pa:ec27eeda-d27f-4288-b491-09dbee0a79f8` | 2026-11-28 15:11:44 | ChatGPT, "gpt-image" |
| Steam Train Gorge | `02_steam_train_gorge.png`, 1254 × 1254 | `2a59f9bbf90f53bf8231e3b444528fb26818dc6fd9d3b63944624d170d5a17af` | `xmp:iid:8a085ce7-c190-49dd-99c9-a59b643717bf` | `urn:c2pa:8b2dcca4-46e7-4cba-a646-0f7f1a7b4724` | 2026-11-28 15:15:05 | ChatGPT, "gpt-image" |
| Fruit Market | `03_fruit_market.png`, 1254 × 1254 | `396102b1fa0fb07f18b9ad5a63cdcb08a3a7b7fd5757511c72be0f79e048827b` | `xmp:iid:6d40193c-b312-47d6-bbc1-93aa5cd9f9db` | `urn:c2pa:48c230e5-3a59-469d-ae18-1548b4e24654` | 2026-11-28 15:31:57 | ChatGPT, "gpt-image" |
| Red Panda Autumn | `04_red_panda_autumn.png`, 1254 × 1254 | `ed59a3e4fde26c12df8dc247f382abeff199cecbe89a94f17f248ee0ce858f61` | `xmp:iid:b2ab851e-ab5a-4cd3-ac51-c04a2db2af0c` | `urn:c2pa:c546fba6-47de-48e5-869b-977a242cd92e` | 2026-11-28 15:33:37 | ChatGPT, "gpt-image" |

**Also recorded for each candidate:**
- The C2PA actions: created, converted, and an invisible watermark applied.
- Source type: IPTC "trained algorithmic media".
- Claim generator: "OpenAI Media Service API".
- These entries were read from the files; the signatures were **not cryptographically validated**.

**Unknown:**
- **Exact prompts.** They aren't embedded in the files and weren't in the conversation history available to this project. The W4-R2 visual briefs describe the intended subjects but can't be confirmed as the prompts used.
- **Exact model version.** C2PA says only "gpt-image".
- **ChatGPT plan tier.** Stated as an individual account.

None of these is invented. **Before production:** re-read the live Terms of Use, recover prompts from the ChatGPT conversation if possible, and get the device test results (W4-R3).
