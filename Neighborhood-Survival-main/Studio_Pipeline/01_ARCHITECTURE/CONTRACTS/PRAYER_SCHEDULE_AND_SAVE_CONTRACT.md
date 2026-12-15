# Draft Data Contract: Prayer Schedule, Time-of-Day & Safe-House Progression (`Track 2A`)

> **Status:** `DRAFT_CONTRACT_OUTSIDE_GAME` (per `GAME_BIBLE.md` Sections 4, 8, 10 & ChatGPT Track 2 rule).  
> **Scope Guard:** Contains **ZERO** modifications to `Game/`. Strictly omits all `[OPEN]` religious specifics (`P8`: school/fiqh edge rulings, exact recitation text/reciter permission, adhan source, female character roster depiction) and story unknowns (`S10–S14`). Awaits Owner's physical wudu/tayammum/prayer video & audio recordings (`PRAYER-3`).

---

## 1. Non-Negotiable Faith Rules (`GAME_BIBLE.md` P1–P7, PRAYER-1..4)

1. **Zero Combat Utility (`P1`):** Prayer NEVER grants combat buffs, healing surges, stamina multipliers, shield auras, or countdown pressure timers.
2. **Respectful Safe Pocket (`P2`, `P3`):** Initiating prayer requires a quiet safe pocket (`~30 m` `[TEST]` radius) with zero alerted enemies nearby. On entry: combat audio fades down, HUD hides cleanly, world calms. Missed prayers stay an unlit/empty ring without gameplay punishment.
3. **Purification Logic (`PRAYER-2`, `P4`):** Water source available -> `WUDU` posture flow; no water source available -> `TAYAMMUM` posture flow.
4. **Posture Table Driven (`PRAYER-4`):** Driven from `~10` reusable posture animation clips mapped by role names under `SkeletonProfileHumanoid` (`BUILD-2` rule 2 & 3), ordered strictly per Owner's recorded reference video. Default playback runs the first unit (`rak'ah`) in full and optionally condenses subsequent units with a quiet counter (`P6`: first prayer at home is full interactive sequence; optional full real-time toggle).
5. **Jama'ah Formation (`P5`):** Rescued/cured kids stand peacefully behind the protagonist in congregational formation (`jama'ah`).
6. **Peaceful Recitation (`P7`):** Recitation uses a calm hold-steady input (no rhythm-score failure, never depicted as a weapon/beam).

---

## 2. Canonical Daily Prayer Table (`PRAYER-1`, Total = 32 Rak'ahs)

| Period ID | Time Window Order | Unit Sequence (Owner Confirmed) | Total Rak'ahs | World / Save Effect (`P3`) |
|---|---|---|---|---|
| `FAJR` | `0` (Prologue Day Start) | `2 farz`, `2 sunnah` *(Owner v0.2 Sec 17 sequence)* | `4` | Advances time window, saves safe-house state |
| `ZUHR` | `1` (Midday) | `4 sunnah`, `4 farz`, `2 sunnah` | `10` | Quiet rest/save checkpoint |
| `ASR` | `2` (Afternoon) | `4 farz` | `4` | Quiet rest/save checkpoint |
| `MAGHRIB` | `3` (Sunset) | `3 farz`, `2 sunnah` | `5` | Quiet rest/save checkpoint |
| `ISHA` | `4` (Night / Cycle End) | `4 farz`, `2 sunnah`, `3 witr` | `9` | Quiet rest/save checkpoint |

---

## 3. Proposed Data Schema (`prayer_schedule.schema.json` Draft for Future Phase 5–7)

```json
{
  "schema_version": 1,
  "status": "DRAFT_CONTRACT_OUTSIDE_GAME",
  "daily_total_rakahs": 32,
  "open_owner_gates": ["P8_fiqh_details", "P8_recitation_audio_license", "P8_adhan_source", "PRAYER3_owner_recordings"],
  "purification_modes": ["WUDU", "TAYAMMUM"],
  "posture_clip_roles": [
    "Pray_Niyyah_Stand",
    "Pray_Qiyam",
    "Pray_Ruku",
    "Pray_Qawmah",
    "Pray_Sujud",
    "Pray_Jalsah",
    "Pray_Tashahhud",
    "Pray_Salam_Right",
    "Pray_Salam_Left",
    "Purify_Wudu_Loop",
    "Purify_Tayammum_Loop"
  ],
  "periods": [
    {
      "id": "FAJR",
      "order": 0,
      "units": [
        { "kind": "FARZ", "count": 2 },
        { "kind": "SUNNAH", "count": 2 }
      ],
      "total_rakahs": 4,
      "home_full_sequence_default": true
    },
    {
      "id": "ZUHR",
      "order": 1,
      "units": [
        { "kind": "SUNNAH", "count": 4 },
        { "kind": "FARZ", "count": 4 },
        { "kind": "SUNNAH", "count": 2 }
      ],
      "total_rakahs": 10,
      "home_full_sequence_default": false
    },
    {
      "id": "ASR",
      "order": 2,
      "units": [{ "kind": "FARZ", "count": 4 }],
      "total_rakahs": 4,
      "home_full_sequence_default": false
    },
    {
      "id": "MAGHRIB",
      "order": 3,
      "units": [
        { "kind": "FARZ", "count": 3 },
        { "kind": "SUNNAH", "count": 2 }
      ],
      "total_rakahs": 5,
      "home_full_sequence_default": false
    },
    {
      "id": "ISHA",
      "order": 4,
      "units": [
        { "kind": "FARZ", "count": 4 },
        { "kind": "SUNNAH", "count": 2 },
        { "kind": "WITR", "count": 3 }
      ],
      "total_rakahs": 9,
      "home_full_sequence_default": false
    }
  ],
  "save_state_contract": {
    "current_period_id": "FAJR",
    "completed_periods": [],
    "missed_periods": [],
    "safe_houses_restored": 0,
    "cameos_rescued_ids": [],
    "dream_foreshadow_clues_found": []
  }
}
```
