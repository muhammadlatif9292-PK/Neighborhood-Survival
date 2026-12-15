# NEIGHBORHOOD SURVIVAL — GAME BIBLE (v0.2)

> **Source Authority**: Imported faithfully from Owner-approved `C:\Users\USER\Downloads\Game Decision Sheet v0.2 (export).md` (dated 6 Dec 2026, Owner: Muhammad Hamad, Status: APPROVED in Section 17).
> **Immutability Rule**: Only the Owner (Muhammad Hamad) may change `CONFIRMED` or approved items. Agents must NOT fabricate answers for `OPEN` items or silently modify approved design principles. Every change must be recorded in `DECISION_LOG.md`.

## Legend
- **CONFIRMED**: Stated and fixed by the Owner unless the Owner changes it.
- **PROPOSED (APPROVED v0.2)**: Proposed defaults approved by the Owner in Section 17 (including `BUILD-1`, `BUILD-2`, `FILES-1`, `NEXT-2` approved in Claude chat message 25).
- **OPEN**: Needs Owner decision. Nobody (human or AI) fills these in silently.
- **TEST**: Starting tuning value to measure on the Tecno Spark; never a rigid spec.

---

## 0. Source Hierarchy
1. This Game Bible (`GAME_BIBLE.md` / `Game Decision Sheet v0.2`) overrides all prior chats and research reports.
2. Section 17 (Approval record and v0.2 rules) takes precedence where it conflicts with Sections 1–16.
3. `deep-research-report.md` is historical background only; its superseded items (Section 13) must NOT be followed.
4. Older prompts referencing a real-neighborhood "Mohalla" layout, Fajr options A/B/C, or real-photo avatars of kids (`SOURCE-1`) are superseded.

---

## 1. Vision (`CONFIRMED`)
- **V1**: A 3D Android survival-horror action game made for family and neighbors, aimed at players aged 15 and older.
- **V2**: The fear, aggression, depth, blood, and action of the best games in the genre are NOT reduced.
- **V3**: The neighbor kids (about 5 to 12) appear as themselves for their joy. They are cameos, not the target players. Their voices are recorded from them in Pashto, with polished English subtitles.
- **V4**: The world is an original, designed, fictional modern world with the look and feel of American-city zombie films and games. It is NOT the real neighborhood.
- **V5**: The protagonist is Muslim. Prayer and religious content bring calm, and give kids, teenagers, and elders curiosity, love, and respect for the practices. It is dignified and never exaggerated. The Owner is the sole authority on this content.
- **V6**: The adventure ends with the hero waking in his normal home: it was a dream.
- **V7**: The hero can be swapped among real local people who want to appear.

---

## 2. Story and World

### CONFIRMED
- **S1**: Opening: Fajr at his intact home. Wudu, prayer, then out the door.
- **S2**: His house sits at a corner of a small residential area. Nothing of the city is visible. The area is destroyed in detail, but he sees no zombies. He explores and investigates. At the corner where the path turns toward the city he meets the real danger. The story is revised from that point.
- **S3**: The block is empty because it was cordoned off (details still open).
- **S4**: Outdoors there are zombies. Closed, dark houses hold ghosts or entities. Entities are handled with pure, restrained recitation, or by closing them into a room.
- **S5**: Some zombies are neighbors (the kids). They cannot be killed, they are funny, they are cured with antidotes found in missions, and they then help restore 2 to 3 houses until they are livable.
- **S6**: The first prayer is at home. When he is away at prayer time he prays outdoors in a safe area. Rest and saving happen in safe areas away from the action.

### APPROVED DEFAULTS (v0.2 Section 17)
- **S7**: One in-game day made of five prayer-anchored periods (Fajr, Dhuhr, Asr, Maghrib, Isha). Each period is one play session, and the prayer is the save point.
- **S8**: Kids in three tiers: 3 feature kids with specific roles and tones, 6 to 10 named kids with one light trait, everyone else neutral. Every kid is cured and helps by the end. None is a villain and none is humiliated.
- **S9**: Three small "wrong morning" clues (for example a stopped clock) are planted so that the dream ending is fair.

- **S10 (`CONFIRMED` — `DEC-019`)**: Hero is **Hamad**, an 18-year-old student and curious/creative AI enthusiast who looks slightly older (beard and moustache), gym-trained (~75–80 kg, ~170 cm), and a carpenter's son comfortable around carpentry and mechanical tools. Kids address him using familiar respectful kinship terms (**"Mashra"**, **"Bayi"**, **"Bayya"**, **"Qari"**) so voice lines fit naturally across hero swaps (`V7`). *(Why he lives in an American-style town remains lightly framed / `OPEN` if further backstory is added later.)*
- **S12 (`CONFIRMED` — `DEC-020`)**: Dual-severity infection — adults become severe, dangerous hostile infected, while neighbor children (5–12) are **mildly infected** (humorous, quirky, Pashto-voiced with English subtitles, never killed/harmed, cured with antidotes found in missions). **World & AI Rule:** Severe infected adults **ignore mildly infected children** and pursue Hamad only.

### OPEN (Needs Owner Decision)
- **S11**: What really caused the outbreak and the cordon.
- **S13**: The exact last scene (dream-waking details).
- **S14**: World architecture choice: Option 1 (American-style mid-rise brick streets + suburban houses, per Owner direction to Claude) vs. Option 2 (European-inspired brick and stone with rural influences, per ChatGPT plan). Claude suggestion: brick-and-stone mid-rise downtown + suburban houses. **Remains OPEN for Owner confirmation.**

---

## 3. Gameplay

### CONFIRMED
- **G1**: Shooting with a mobile feel, martial arts and athletic movement that interacts with the environment, survival with real scarcity.
- **G2**: Escape run: endless-run style, varied so it never feels the same, harder the longer he runs. Ends by death or switching to fight once he has ammo/weapon. Missions need free play; a run yields only some resources. Separate endless-run mode in the app. Wide, action-heavy moves, not low-level Temple Run style.
- **G3 (`CONFIRMED` — Mode-Specific Controls, `DEC-015` & `DEC-021`)**: Controls are **mode-specific**, not a universal swipe scheme:
  - **Free Mode / Exploration:** Left-half relative drag moves Hamad; right-half drag directs camera orientation (`YawMode.MANUAL`). Directional Escape Run swipes are **disabled** in Free Mode.
  - **Escape Run Mode:** Left-half relative drag steers laterally inside the run corridor; right-half 4-way directional swipes trigger Vault/Jump, Slide, Dodge Left, and Dodge Right (`YawMode.FIXED` + look-ahead); camera look is disabled; Fight button appears when unlocked.
  - **Combat / Indoor Horror:** Preserve manual camera orientation plus dedicated mode-appropriate contextual/combat controls (`>= 48 dp` safe-area HUD buttons registered via multi-owner ignore-rectangle registry). Genuine mode switches atomically clear active touch state.
- **G4**: Free play includes houses, a clinic, shops, and weapon shops.
- **G4B (`APPROVED CONCEPT` — Early Prologue & Weapon Progression, `DEC-022`)**: Approved early sequence: Fajr intact bedroom -> foggy ruined street -> hand-to-hand survival -> taking damage + Escape prompt -> Escape Run -> bandage discovery & recovery -> helping the first mildly infected child -> finding an old, rust-stiffened/seized revolver + limited ammunition -> revolver jams -> humorous machine oil exchange with the child -> short, fictional, simplified maintenance interaction -> defending the immediate area -> finding and equipping a **hollow steel pipe** for close combat once rounds are exhausted.

### APPROVED DEFAULTS (v0.2 Section 17)
- **G5**: One shared third-person controller for exploration, combat, the escape run, and indoor horror.
- **G6**: The run is built from hand-authored chunks (entry/exit points, obstacle tags, difficulty rating) chosen by a run director. Steering is free within a wide road. Automated validator checks that every chunk pairing can be cleared.
- **G7**: Run-to-fight loads a prebuilt arena instead of switching seamlessly.
- **G8**: Difficulty presets: Casual, Standard, Hardcore.
- **G9**: Fear comes from scarcity, sound, light, vulnerability, uncertainty, and restraint. No jump scares.
- **G10**: Entities follow their own rules, separate from zombie AI, and are shown only briefly (the glimpse rule: ≤2 s).
- **G11**: The kids are never hurt or killed. Their fear (`Calm`, `Rattled`, `Panicking`, `Bolts`) creates tension, and failure costs time, noise, or a rescue.
- **G12**: Impact stack: hit-stop, directional hit reactions, damage states (swapped meshes, no runtime dismemberment), blood decals, limited ragdoll, layered audio, haptics.

### OPEN
- **G13**: Exact revolver ammunition count (3 rounds is a `[TEST]` prototype candidate only, NOT locked), damage/balance values, empty-revolver equip behavior, hollow steel pipe mechanics/weight/durability/condition/impact/animations/discovery timing, broader weapon list, enemy roster, and economy (Claude suggestion: everything looted, no currency, no real-money purchases).

---

## 4. Prayer and Faith Content (Owner Authority)
- **PRAYER-1 (CONFIRMED)**: Prayer units shown in the game as specified by Owner:
  - Fajr: `2 farz, 2 sunnah` (Owner edit in v0.2 Section 17; Owner's recorded video shows performance order and animation follows the video).
  - Zuhr: `4 sunnah, 4 farz, 2 sunnah` (10)
  - Asr: `4 farz` (4)
  - Maghrib: `3 farz, 2 sunnah` (5)
  - Isha: `4 farz, 2 sunnah, 3 witr` (9)
  - Total: 32 rak'ahs per day.
- **PRAYER-2 (CONFIRMED)**: The hero performs tayammum when no water is available.
- **PRAYER-3 (CONFIRMED)**: Owner will record reference video of wudu, tayammum, and prayer, plus audio (animation reference and recitation/ambient source; Owner decides what is used).
- **PRAYER-4 (APPROVED DEFAULT)**: Build prayer from ~10 reusable posture clips driven by a unit data table; default presentation plays first unit in full and condenses remaining units with a rak'ah counter (full real-time optional; subject to Owner call).
- **P1–P7 (APPROVED DEFAULTS)**:
  - **P1**: Prayer never gives combat power/buffs and has no countdown timer.
  - **P2**: Long prayer window; requires a safe pocket with no alerted enemies nearby; missed prayer stays an empty ring without penalty.
  - **P3**: Prayer saves, rests, and advances time. Combat audio fades, HUD disappears, world calms.
  - **P4**: Tayammum when no water is available.
  - **P5**: Cured kids stand behind hero in jama'ah as they join.
  - **P6**: First prayer at home is full interactive sequence; later field prayers may be condensed with optional learn overlay.
  - **P7**: Recitation is a calm hold-steady input with no scoring and no failure; never a weapon or beam.
- **P8 (PARTLY OPEN — Owner Only)**: Which school's details to depict (Hanafi assumed), exact recitation content and reciter permission, adhan source, and whether women appear in the hero roster and how they are shown.

---

## 5. Audio and Language
- **A1 (CONFIRMED)**: Kids' voices are recorded in Pashto, with English subtitles.
- **A2 (APPROVED)**: Line bible (`LINE_BIBLE.csv`) with ID, speaker, trigger, Pashto text, transliteration, English subtitle, emotion, max length, and file name; Mono WAV, same room/mic distance, 3 takes per line + room tone.
- **A3 (APPROVED)**: Subtitles: 2 lines max, ~40 chars/line, speaker color, background opacity slider, 3 sizes, on by default.
- **A4 (OPEN)**: Does the hero speak, and in what language? Other voices? Music source?

---

## 6. Kids, Likeness and Consent (`APPROVED v0.2`)
- **K1**: Written parental consent per child covering face likeness, zombified look, voice, name, and any public posting.
- **K2**: Each kid gets one moment; ending shows all at the door with name cards.
- **K3**: One hidden personal message from the Owner for each kid.
- **K4**: Stylized lookalikes, not photoreal scans.

---

## 7. Art Direction (`APPROVED v0.2`)
- **R1**: Stylized realism: strong silhouettes, expressive faces, fog, and baked lighting for mood and performance.
- **R2**: Modular building kit of 6–8 facade pieces, reused.
- **R3**: One humanoid skeleton shared by hero, kids, and enemies for animation reuse.
- **R4**: Close-up face quality only for hero in cutscenes.

---

## 8. Technical & Asset Architecture (`CONFIRMED / APPROVED v0.2`)
- **T1 (CONFIRMED)**: Development laptop: Panasonic CF-31 (4 GB RAM, 240 GB SSD; verified locally as `CF-31JBGEF1M`, i5-2520M, Intel HD 3000 running Godot 4.3 Compatibility via ANGLE). Test phone: Tecno Spark (2024), Android 13. Colab for heavy batch processing.
- **T2 / TECH-1 (RESOLVED)**: Engine confirmed: **Godot 4.3**, **GL Compatibility** renderer, **GDScript**.
- **TECH-2 (APPROVED)**: Spark Go 2024 class is the performance floor (`Low` preset: 30 fps default, Compatibility renderer, baked/no real-time lights, blob shadows, fog, strict memory budget ~800 MB target, 6–10 active zombies `[TEST]`).
- **T6 (APPROVED)**: Source code and docs in a private Git repository; large asset archives, originals, builds, and backups in Google Drive; never put entire asset archives in Git.
- **T7 (APPROVED)**: Cloud build loop (GitHub Actions Linux APK build or Colab APK packaging) until/unless local Android export toolchain is verified.
- **T8 (APPROVED)**: Performance is measured on the real Tecno phone, never guessed.
- **T9 (OPEN — needs ADB check)**: Exact Tecno Spark model string, chipset, and RAM.
- **Asset & Build Rules (Section 17 + `BUILD-1` + `BUILD-2` + `FILES-1` + `NEXT-2`, Approved in Claude Msg 25)**:
  - **Private Prototype Rule**: Placeholder assets from existing games stay strictly on the Owner's own phone for private local testing and are replaced before any APK leaves the Owner's phone. Claude will not process/convert/retarget commercial rips or translate decompiled code. Decompiled constants (e.g., Mirror's Edge / Free Fire) are used only by the Owner as starting guesses in `tuning.json`, tuned on device.
  - **BUILD-1 (Build Profiles)**:
    - `PRIVATE_DEV`: Allows any prototype asset, package ID ending in `.private`, shows `PRIVATE` watermark.
    - `SHARE`: Fails build if any model, texture, sound, or script is not listed in `ASSET_REGISTER.csv` / `ASSET_MANIFEST.csv` with `rights_status == CLEARED`. Only `SHARE` builds leave the Owner's phone.
  - **BUILD-2 (7 Replaceability Rules)**:
    1. Every visual sits in a slot scene (`PlayerVisual`, `ZombieVisual`, `PropVisual`); code never reaches into mesh children.
    2. Animations are called by role name (`Run`, `Vault`, `Slide`, `HitReact`, `Knockdown`, `Pray`), never file name.
    3. One skeleton standard: Godot humanoid bone map.
    4. One unit scale: `1 unit = 1 meter`, character height ~`1.75 m` set at import.
    5. Collision shapes are primitives independent of mesh.
    6. Gameplay constants live in one data file (`tuning.json`) with source notes, tuned on the test phone.
    7. Every asset has a manifest row (`path`, `type`, `source`, `rights_status` [`CLEARED`, `PRIVATE_ONLY`, `UNKNOWN`], `role`, `replace_with` + license/attribution tracking).
  - **FILES-1**: Core Studio files (`GAME_BIBLE.md`, `ASSET_MANIFEST.csv`/`ASSET_REGISTER.csv`, `TASKS.md`/task folders, build/test reports; `TECH_SPEC.md` after 002a; `PRAYER_SPEC.md` after recordings; `STORY.md` after S10–S13; `LINE_BIBLE.csv` when voice recording starts).
  - **NEXT-2**: Execute Task 002a with primitives only, measured on the Tecno Spark.

---

## 9. Roadmap & Gates (`APPROVED v0.2`)
- **Phase 0**: Decisions + Gate 0 hardware check (PASSED).
- **Phase 1**: Blank/test Android build installed on phone.
- **Phase 2 (`Task 002a`)**: Greybox controller, camera, touch input, debug overlay, APK measured on Tecno Spark.
- **Phase 3 (`Task 002b`)**: Run prototype (free steering, vault, slide, dodge, chunks, validator, one chase). Gate: stable 30 fps (60 optional), 0 unclearable pairs, 3 testers play 5 min unprompted.
- **Phase 4**: Combat + one zombie.
- **Phase 5**: Prologue slice (bedroom, Fajr, empty block, the turn, first run).
- **Phase 6**: Dark house slice (presence, seal/purify).
- **Phase 7**: Day loop (Fajr–Isha, 2 kids cured).
- **Phase 8**: Content, voices, subtitles, polish.
- **Phase 9**: Release candidate (device tests, consents, rating questionnaire).

---

## 10. Starting Test Values (`[TEST]` — Not Requirements)
- Run speed: `6 m/s` early, `11 m/s` cap on Standard (`9 m/s` Casual, `13 m/s` Hardcore).
- Telegraph window: `1.2 s` early, `0.9 s` floor on Standard (`1.2 s` Casual, `0.7 s` Hardcore).
- Gap meter: starts `30 m`, `~8 m` lost per stumble, `~2 m` gained per perfect move.
- Chunks: `40–60 m` each, `8–12` per biome, no repeat within last 6; first story chase `~500 m`.
- Active zombies: `6–10` starting floor on Spark Go class (`12–20` upper test); halved anim updates >15 m.
- Touch targets: `>= 48 dp`.
- Safe-pocket radius (`~30 m`), spacing (`~2 min`), prayer durations (`~40–90 s`), session length (`~15–20 min`): all `[TEST]`.
