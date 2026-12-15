# Draft Data Contract: Non-Harmable Cameo Guard & Pashto/English Subtitle System (`Track 2B`)

> **Status:** `DRAFT_CONTRACT_OUTSIDE_GAME` (per `GAME_BIBLE.md` Sections 3, 5, 6 & ChatGPT Track 2 rule).  
> **Scope Guard:** Contains **ZERO** modifications to `Game/`. Does **NOT** invent any child character lines, names, hero dialogue (`A4` `[OPEN]`), or likeness data (`K1` written parental consent mandatory).

---

## 1. Centralized Non-Harmable Entity Rule (`G11`, `K1–K4`)

Instead of ad-hoc checks scattered per weapon script, every targeting, melee, firearm, blast, and reticle query MUST route through a single **Central Safety Target Filter**:

| Combat / Targeting Vector | Mandatory Behavior on `PROTECTED_CAMEO` |
|---|---|
| Aim Reticle / Line-of-Sight Sweep | Weapon visually lowers cleanly; fire trigger suppressed while ray intersects `PROTECTED_CAMEO` volume |
| Aim Assist / Auto-Aim / Lock-On | Strictly excluded from candidate list at filter level |
| Ballistic Raycast / Projectile Hit | Never registers hit reaction, blood decal, damage event, stagger, or knockdown (`0` damage) |
| Area Blast / Splash / Hazard Volume | Masked out at collision-filter & resolver level |
| Melee Arc / Finisher Query | Never selects `PROTECTED_CAMEO` as valid target |

### Cameo Fear State Machine (`G11`)
Protected cameos NEVER take health damage; instead they track emotional state cleanly:
- `CALM` -> `RATTLED` -> `PANICKING` -> `BOLTS`
- Failure state creates tension/noise/rescue cost (`G11`) — never harm or gore.

---

## 2. Localization & Subtitle Contract (`A1–A3`, Pashto Audio + English Subtitles)

Matches `GAME_BIBLE.md` rules (`Mono WAV`, same room/mic distance, 3 takes + room tone; max `2 lines`, `~40 chars/line`; speaker color; background opacity slider; 3 UI font sizes; ON by default):

### `LINE_BIBLE.csv` Schema Header (Ready for Future Phase 8 Voice Session)
```csv
line_id,speaker_id,cameo_tier,trigger_event,pashto_text,transliteration,english_line_1,english_line_2,emotion_tag,max_chars_per_line,audio_wav_path,consent_id,recording_status
```

### Subtitle UI Accessibility & Display Settings Contract
```json
{
  "schema_version": 1,
  "status": "DRAFT_CONTRACT_OUTSIDE_GAME",
  "subtitles_enabled_default": true,
  "max_visible_lines": 2,
  "max_chars_per_line": 40,
  "size_presets_sp": {
    "SMALL": 14,
    "MEDIUM": 18,
    "LARGE": 22
  },
  "default_size_preset": "MEDIUM",
  "background_opacity_range": [0.0, 0.9],
  "default_background_opacity": 0.65,
  "speaker_color_hex_map": {
    "HERO": "#E2E8F0",
    "CAMEO_DEFAULT": "#FDE68A"
  },
  "open_gates": ["A4_hero_voice_language", "A4_music_source", "K1_parental_consents_signed", "Owner_Pashto_recordings"]
}
```
