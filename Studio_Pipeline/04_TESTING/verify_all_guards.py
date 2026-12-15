import json
import pathlib
import re
import subprocess
import yaml

_WIN_REPO = pathlib.Path(r"E:\NEIGHBORHOOD_SURVIVAL")
REPO = _WIN_REPO if _WIN_REPO.exists() else pathlib.Path(__file__).resolve().parents[2]
GAME = REPO / "Game"
BASE_002A_TAG = "milestone-01-002a-v3-287a339"
# Narrow approved exceptions:
# - TASK_005A-3 / DEC-021: touch_input.gd evolved for keyed multi-owner HUD registry -> GUARD_7B
# - TASK_006 / DEC-024: project.godot run/main_scene launch switch -> GUARD_7C
APPROVED_005A_EVOLVED_002A_FILES = {"Game/scripts/touch_input.gd", "Game/project.godot"}

# 1. YAML check
yml_path = REPO / ".github" / "workflows" / "build_android_private_dev.yml"
yml_text = yml_path.read_text(encoding="utf-8")
parsed_yml = yaml.safe_load(yml_text)
required_shas = [
    "actions/checkout@11d5960a326750d5838078e36cf38b85af677262",
    "actions/setup-java@d1374f8ac74474200d16ef8ecee22c7ae7a51880",
    "actions/cache@0057852bfaa89a56745cba8c7296529d2fc39830",
    "actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02",
]
missing_shas = [s for s in required_shas if s not in yml_text]
print("GUARD_YAML:", "OK" if not missing_shas else f"MISSING {missing_shas}")

# 2. Docs git tracking guard
docs_tracked = subprocess.check_output(["git", "-C", str(REPO), "ls-files", "Docs/"], text=True).strip()
print("GUARD_1_DOCS_UNTRACKED:", "PASS" if docs_tracked == "" else f"FAIL ({docs_tracked})")

# 3. Forbidden folders
bad_dirs = [str(d) for d in [GAME / "data", GAME / "docs", REPO / "Specs"] if d.exists()]
print("GUARD_2_NO_FORBIDDEN_DIRS:", "PASS" if not bad_dirs else f"FAIL ({bad_dirs})")

# 4. Forbidden media assets in Game/
bad_exts = {".fbx", ".glb", ".gltf", ".obj", ".png", ".jpg", ".wav", ".ogg", ".mp3"}
bad_assets = []
for f in GAME.rglob("*"):
    if ".godot" in f.parts:
        continue
    if f.is_file() and f.suffix.lower() in bad_exts:
        bad_assets.append(str(f.relative_to(REPO)))
print("GUARD_3_NO_MEDIA_IN_GAME:", "PASS" if not bad_assets else f"FAIL ({bad_assets})")

# 5. Player decoupling guard (case-insensitive, whitelisting COMBAT enum and VaultPlan)
player_txt = (GAME / "scripts" / "player.gd").read_text(encoding="utf-8")
sanitized = re.sub(r"\bVaultPlan\b", "", player_txt)
sanitized = re.sub(r"\bCOMBAT\b", "", sanitized)
sanitized_lower = sanitized.lower()
forbidden_tokens = [
    "touchinput", "camerarig", "camera3d", "springarm",
    "shapecast", "raycast", "vaultsensor", "vaultcandidate", "vaultobstacle",
    "chunk", "rundirector", "fight", "hazard",
    "weapon", "ammo", "hitbox", "hurtbox",
    "damage", "enemy", "zombie", "inventory", "combat"
]
hits = [tok for tok in forbidden_tokens if tok in sanitized_lower]
print("GUARD_4_PLAYER_DECOUPLED:", "PASS" if not hits else f"FAIL ({hits})")

# 6. Zero Light3D shadow_enabled=true in chunks, chunk_lab, fight_test_arena, combat_foundation_test, or combat_loop_test
shadow_hits = []
chunk_scene_targets = list((GAME / "chunks").glob("*.tscn")) + [
    GAME / "scenes" / "chunk_lab.tscn",
    GAME / "scenes" / "fight_test_arena.tscn",
    GAME / "scenes" / "combat_foundation_test.tscn",
    GAME / "scenes" / "combat_loop_test.tscn",
]
for sf in chunk_scene_targets:
    if sf.exists():
        stxt = sf.read_text(encoding="utf-8")
        if re.search(r"shadow_enabled\s*=\s*true", stxt, re.IGNORECASE):
            shadow_hits.append(str(sf.relative_to(REPO)))
print("GUARD_5_NO_SHADOW_LIGHTS_IN_CHUNKS:", "PASS" if not shadow_hits else f"FAIL ({shadow_hits})")

# 7. Zero Player references in chunk_lab
lab_bad = []
for lf in [GAME / "scripts" / "chunk_lab.gd", GAME / "scenes" / "chunk_lab.tscn"]:
    if lf.exists():
        ltxt = lf.read_text(encoding="utf-8")
        if re.search(r"\bPlayer\b|res://scenes/player\.tscn|res://scripts/player\.gd", ltxt):
            lab_bad.append(str(lf.relative_to(REPO)))
print("GUARD_6_CHUNK_LAB_ISOLATED:", "PASS" if not lab_bad else f"FAIL ({lab_bad})")

# 8. Frozen TASK_002A files match milestone-01-002a-v3-287a339
# (narrow exceptions: touch_input.gd -> GUARD_7B, project.godot -> GUARD_7C)
protected_002a_strict = [
    "Game/scripts/camera_rig.gd",
    "Game/scripts/tuning.gd",
    "Game/scripts/perf_logger.gd",
    "Game/scenes/main.tscn",
]
changed_002a = subprocess.check_output(
    ["git", "-C", str(REPO), "diff", "--name-only", BASE_002A_TAG, "--", *protected_002a_strict],
    text=True
).strip()
print("GUARD_7_002A_UNTOUCHED_FILES_INTACT:", "PASS (narrow exceptions: touch_input.gd -> GUARD_7B, project.godot -> GUARD_7C)" if changed_002a == "" else f"FAIL ({changed_002a})")

# 8B. Replacement TouchInput, Mode-Switch Clearing & Multi-Owner HUD Registry contract guard (TASK_005A-2 / TASK_005A-3)
touch_contract_issues = []
touch_src = (GAME / "scripts" / "touch_input.gd").read_text(encoding="utf-8")
for req_sym in [
    "var look_channel_enabled",
    "var escape_swipes_enabled",
    "func is_escape_swipes_active(",
    "func clear_all_touches(",
    "func register_ignore_rects(",
    "func unregister_ignore_rects(",
    "func has_ignore_rect_owner(",
    "func get_ignore_rects_for_owner(",
    "func get_all_ignore_rects(",
    "var _ignore_rect_owners",
]:
    if req_sym not in touch_src:
        touch_contract_issues.append(f"touch_input_missing:{req_sym}")

router_src = (GAME / "scripts" / "gameplay_router.gd").read_text(encoding="utf-8")
set_mode_match = re.search(r"func set_mode\(.*?\n(?=func |\Z)", router_src, re.DOTALL)
if not set_mode_match or "clear_all_touches()" not in set_mode_match.group(0):
    touch_contract_issues.append("gameplay_router_missing:clear_all_touches_in_set_mode")
if "_sync_input_routing(" not in router_src or "set_escape_swipes_enabled(" not in router_src:
    touch_contract_issues.append("gameplay_router_missing:mode_input_routing")

for hud_rel in ["scripts/debug_overlay.gd", "scripts/combat/combat_debug_panel.gd"]:
    hud_src = (GAME / hud_rel).read_text(encoding="utf-8")
    if "register_ignore_rects(" not in hud_src or "unregister_ignore_rects(" not in hud_src:
        touch_contract_issues.append(f"{hud_rel}:missing_keyed_registry_calls")
    if "set_ignore_rects(" in hud_src:
        touch_contract_issues.append(f"{hud_rel}:legacy_flat_set_ignore_rects")

print("GUARD_7B_TOUCH_INPUT_AND_ROUTER_CONTRACT:", "PASS" if not touch_contract_issues else f"FAIL ({touch_contract_issues})")

# 8C. Replacement Project Main Scene contract guard (TASK_006 / DEC-024)
project_godot_issues = []
allowed_main_scenes = {
    'run/main_scene="res://scenes/main.tscn"',
    'run/main_scene="res://scenes/act1_world_lab.tscn"',
}
try:
    base_pg_lines = subprocess.check_output(
        ["git", "-C", str(REPO), "show", f"{BASE_002A_TAG}:Game/project.godot"],
        text=True, encoding="utf-8"
    ).splitlines()
    cur_pg_lines = (GAME / "project.godot").read_text(encoding="utf-8").splitlines()
    if len(cur_pg_lines) != len(base_pg_lines):
        project_godot_issues.append(f"line_count_changed:{len(base_pg_lines)}->{len(cur_pg_lines)}")
    else:
        diff_idxs = [i for i in range(len(base_pg_lines)) if cur_pg_lines[i] != base_pg_lines[i]]
        if len(diff_idxs) > 1:
            project_godot_issues.append(f"multiple_lines_changed:{[i + 1 for i in diff_idxs[:5]]}")
        elif len(diff_idxs) == 1:
            idx = diff_idxs[0]
            if not base_pg_lines[idx].startswith("run/main_scene=") or not cur_pg_lines[idx].startswith("run/main_scene="):
                project_godot_issues.append(f"non_main_scene_diff_at_line_{idx + 1}")
        main_scene_lines = [ln for ln in cur_pg_lines if ln.startswith("run/main_scene=")]
        if len(main_scene_lines) != 1 or main_scene_lines[0] not in allowed_main_scenes:
            project_godot_issues.append(f"invalid_main_scene:{main_scene_lines}")
except Exception as exc:
    project_godot_issues.append(f"error:{exc}")
print("GUARD_7C_PROJECT_MAIN_SCENE_ONLY:", "PASS" if not project_godot_issues else f"FAIL ({project_godot_issues})")

# 9. tuning.json append-only provenance & range check (G2)
tuning_bad = []
try:
    base_tuning_raw = subprocess.check_output(
        ["git", "-C", str(REPO), "show", f"{BASE_002A_TAG}:Game/configuration/tuning.json"],
        text=True, encoding="utf-8"
    )
    base_tuning = json.loads(base_tuning_raw)
    cur_tuning = json.loads((GAME / "configuration" / "tuning.json").read_text(encoding="utf-8"))
    def flatten(d, prefix=""):
        out = {}
        if isinstance(d, dict):
            if "value" in d and "source" in d:
                out[prefix] = d
            else:
                for k, v in d.items():
                    if k == "schema_version":
                        continue
                    np = f"{prefix}.{k}" if prefix else k
                    out.update(flatten(v, np))
        return out
    base_flat = flatten(base_tuning)
    cur_flat = flatten(cur_tuning)
    for k, v in base_flat.items():
        if k not in cur_flat or cur_flat[k] != v:
            tuning_bad.append(f"modified_or_deleted:{k}")
    for k, v in cur_flat.items():
        if k not in base_flat:
            if not v.get("source") or not v.get("unit") or v.get("status") != "TEST":
                tuning_bad.append(f"bad_meta:{k}")
            val = v.get("value")
            if isinstance(val, (int, float)) and not isinstance(val, bool):
                if "min" not in v or "max" not in v or not (v["min"] <= val <= v["max"]):
                    tuning_bad.append(f"out_of_range:{k}")
except Exception as exc:
    tuning_bad.append(f"error:{exc}")
print("GUARD_8_TUNING_APPEND_ONLY:", "PASS" if not tuning_bad else f"FAIL ({tuning_bad})")

# 10. Zero ellipsis placeholder guard across all Game scripts/tests/resources/scenes
ell_hits = []
for sub in ["scripts", "tests", "resources", "scenes"]:
    for f in (GAME / sub).rglob("*"):
        if f.is_file():
            for ln_no, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
                s = line.strip()
                if s == "..." or s.startswith("# ..."):
                    ell_hits.append(f"{f.relative_to(REPO)}:{ln_no}")
print("GUARD_9_NO_ELLIPSES:", "PASS" if not ell_hits else f"FAIL ({ell_hits})")

if any([missing_shas, docs_tracked, bad_dirs, bad_assets, hits, shadow_hits, lab_bad, changed_002a, touch_contract_issues, project_godot_issues, tuning_bad, ell_hits]):
    raise SystemExit(1)
print("ALL_LOCAL_REPO_GUARDS: PASS")
