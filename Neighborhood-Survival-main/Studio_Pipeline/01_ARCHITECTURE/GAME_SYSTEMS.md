# NEIGHBORHOOD SURVIVAL — GAME SYSTEMS MAP

> **Authority**: Derived strictly from `00_CONTROL/GAME_BIBLE.md` (v0.2). Items marked `[OPEN]` await Owner decisions. Items marked `[TEST]` are starting tuning ranges, not locked values.

---

## 1. Core Architectural Principle (`G5`)
All gameplay modes share **one reusable Third-Person Player Controller & Camera Foundation**, switching behavior profiles/conditions rather than duplicating player movement code:

| Mode / Experience | Core Loop Role | What Changes | What Stays Shared |
| :--- | :--- | :--- | :--- |
| **Exploration** | Empty cordoned block, clues, looting, navigation | Free third-person movement & world interaction | Player controller, camera rig, animation roles, tuning |
| **Combat (Melee & Guns)** | Outdoor zombie encounters (`V2` full intensity, `G1`) | Weapons, aiming, martial arts, hit-stop, damage reactions, Fight button active | Player controller, camera, hit/stamina state |
| **Escape Run** | Signature wide-steering parkour chase (`G2`, `G6`) & endless mode | Forward pursuit pressure, wide directional steering, chunk director, vault/slide/dodge, gap meter | Same controller (`G5`), traversal actions, camera |
| **Indoor Horror (Dark Houses)** | Investigation & entity encounters (`S4`, `G10`) | Flashlight, no weapons drawn indoors, presence meter, seal vs. calm recitation (`P7`) | Player controller, camera, interaction |
| **Safe Areas & Restoration** | Cured kids, safe houses, prayer, clinic/shops (`S5`, `S6`, `G4`, `P1–P6`) | Combat HUD hidden, audio ducking, prayer sequence, restoration beats | World state, save checkpoint, character slots |

---

## 2. System Breakdown

1. **Player & Traversal Foundation** (`Milestone 01 / Task 002a` starts here)
   - Third-person `CharacterBody3D` controller with `PlayerVisual` slot (`BUILD-2`).
   - Two-thumb mobile input (`G3`): left-half relative drag (steering/speed blend), right-half directional swipes (jump/vault, slide, left/right dodge), contextual Fight button later.
   - Stamina & injury feedback (limping when hurt, per `GAME_BIBLE` & Claude v0.2 pillars).

2. **Escape-Run System** (`Task 002b+`)
   - Free directional steering on a wide path (NOT rigid 3-lane Temple Run).
   - Hand-authored `40–60 m` (`[TEST]`) chunks with entry/exit tags, obstacle tags (`vault`, `slide`, `dodge`), difficulty ratings, and automated pair clearability validator (`G6`).
   - Pursuing horde + gap meter (`~30 m` `[TEST]` start).
   - Run-to-fight transitions into prebuilt arena (`G7`); standalone Endless Run mode in menu (`G2`).

3. **Combat & Impact System** (`Phase 4+`)
   - Loadout: 1 melee, 1 sidearm, 1 long gun, throwables; loot-only economy (`G13` `[OPEN]` details).
   - Martial arts / melee & parry/dodge timing inspired by reference schemas (`Docs/PhantomBlade_*`, `Docs/Sifu_*`, `Docs/MirrorsEdge_*`) implemented as clean GDScript driven by `tuning.json` (`Section 17`).
   - Impact stack (`G12`): 3–6 frame hit-stop, directional hit reactions, 3 mesh-swapped damage states (no runtime dismemberment), pooled blood decals, limited ragdoll on kills, layered audio, haptics.

4. **Enemy System (Zombies)**
   - Shared humanoid rig (`R3`), `6–10` active on Spark Go class (`TECH-2` `[TEST]`), halved animation updates beyond `~15 m`.
   - Detection, pursuit, grab/attack, attack-token fairness (custom fresh GDScript).

5. **Neighbor Kids & Cure Loop** (`S5`, `S8`, `G11`, `A1`)
   - 3 cameo tiers (3 feature kids, 6–10 named kids, neutral cameos); shared rig + variation data record.
   - Cannot be hurt/killed; gun lowers on aim; panic state machine (`Calm -> Rattled -> Panicking -> Bolts`).
   - Catch-chase cure loop + antidote sources; cured kids help restore 2–3 houses and join behind hero in jama'ah (`P5`).
   - Pashto recorded kid voices with 2-line English subtitles (`A1–A3`); Album & Photo Mode in safe areas.

6. **Indoor Horror & Supernatural Entities** (`S4`, `G10`, `P7`)
   - Separate AI/rules from zombies; glimpse rule (`<= 2 s` visual exposure); environmental cues (cold, shadows, sound, moving props).
   - Presence meter; player chooses to seal the room or calm-purify via hold-steady recitation (no failure/scoring, never a weapon/beam).

7. **Prayer, Day Cycle & Story Progression** (`S1–S9`, `PRAYER-1..4`)
   - 5 prayer-anchored periods (`Fajr`, `Dhuhr`, `Asr`, `Maghrib`, `Isha`) = 1 in-game day (`32` total rak'ahs per `PRAYER-1`).
   - First prayer at home (bedroom mat, bathroom wudu); away prayers in hard-safe field pockets (water wudu or tayammum).
   - Long windows (no countdown timers), missed prayer = empty ring, no combat buffs.
   - Bookended by Fajr waking ("it was a dream") + planted clues (`S9`) + kids knocking at the door.

8. **Open Design Areas (`[OPEN]` — Must Not Be Invented by AI)**
   - Working title, hero name/age/kinship term (`S10`), outbreak/cordon truth (`S11`), why kids are gentle (`S12`), exact ending beat (`S13`), American vs. hybrid brick/stone architecture choice (`S14`), weapon/enemy roster (`G13`), open faith details in `P8`, hero voice/music (`A4`).
