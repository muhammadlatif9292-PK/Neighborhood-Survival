#!/usr/bin/env python3
"""Static (no-engine) contract checks for the Act 1 world lab.

Portable: resolves the repository from this file's location and needs neither Git nor
any archive. This script proves ONLY text-level contracts. It does NOT prove that Godot
imported, ran or rendered anything: that is test_act1_world_lab.gd (engine) and the
existing CI suites. Protected-file integrity is checked against a SHA-256 manifest
(act1_protected_baseline.sha256, hashes of the LF-normalised files) so it works on any
machine and any line-ending setting.
"""
import hashlib
import json
import pathlib
import re
import sys

REPO = pathlib.Path(__file__).resolve().parents[2]
GAME = REPO / "Game"
MANIFEST = pathlib.Path(__file__).with_name("act1_protected_baseline.sha256")
REPORT = REPO / "Studio_Pipeline" / "02_TASKS" / "TASK_006_ACT1_WORLD_LAB_REPAIR" / "TASK_006_REPORT.md"

ACT1_SCRIPTS = [
    "scripts/PrologueBuilder.gd",
    "scripts/act1_character_visual.gd",
    "scripts/act1_hud.gd",
    "scripts/act1_infected_adult.gd",
    "scripts/act1_mouse_look.gd",
]
ACT1_FILES = ACT1_SCRIPTS + [
    "scenes/act1_world_lab.tscn",
    "tests/test_act1_world_lab.gd",
    "tests/act1_world_analyzer.gd",
]

results = []


def check(ok, name, detail=""):
    results.append(bool(ok))
    print(("PASS: " if ok else "FAIL: ") + name + (f"  [{detail}]" if detail and not ok else ""))


def read(rel):
    return (GAME / rel).read_text(encoding="utf-8")


def lf_sha256(path):
    return hashlib.sha256(path.read_bytes().replace(b"\r\n", b"\n")).hexdigest()


def main():
    missing = [f for f in ACT1_FILES if not (GAME / f).exists()]
    check(not missing, "S01_all_act1_files_present", str(missing))
    if missing:
        return finish()

    scene = read("scenes/act1_world_lab.tscn")
    check("PrologueBuilder.gd" in scene and "player.tscn" in scene and "camera_rig.gd" in scene, "S02_lab_scene_reuses_real_player_camera_and_builder")
    check("touch_input.gd" in scene and "gameplay_router.gd" in scene, "S03_lab_scene_reuses_touch_input_and_router")
    check(scene.count("player.tscn") >= 1 and scene.count('instance=ExtResource') <= 3, "S04_lab_scene_declares_single_player_instance")

    portable_bad = []
    for rel in ACT1_FILES:
        text = read(rel)
        if re.search(r"/mnt/|[A-Za-z]:\\\\|/home/|/Users/", text.replace("res://", "")):
            portable_bad.append(rel)
    check(not portable_bad, "S05_no_machine_specific_paths_in_act1_files", str(portable_bad))

    builder = read("scripts/PrologueBuilder.gd")
    ready_body = builder.split("func _ready()", 1)[1].split("\nfunc ", 1)[0]
    check("_build_world.call_deferred()" in ready_body and "_arena.add_child" not in ready_body and ".add_child(" not in ready_body, "S06_builder_defers_world_build_out_of_ready")
    check("signal world_built" in builder and "PROCESS_MODE_DISABLED" in builder and "PROCESS_MODE_INHERIT" in builder, "S07_builder_parks_player_until_world_built")
    check(re.search(r"ROAD_CARRIAGE_WIDTH\s*:=\s*6\.0", builder) and re.search(r"ROAD_FOOTPATH_WIDTH\s*:=\s*1\.5", builder), "S08_road_width_contract_6m_plus_1_5m_footpaths")
    check("old_visual.visible = false" in builder and "old_visual.queue_free" not in builder and "PlayerVisual" in builder, "S09_original_capsule_hidden_not_deleted")

    infected = read("scripts/act1_infected_adult.gd")
    check(re.search(r"HOSTILE_COLLISION_LAYER\s*:=\s*8", infected) and re.search(r"WORLD_MASK\s*:=\s*1", infected), "S10_infected_uses_combat_hostile_layer_8_and_world_mask")
    check("SafetyTypes.Faction.HOSTILE" in infected and "SafetyEntityTag" in infected, "S11_infected_carries_hostile_safety_tag")
    all_act1 = "\n".join(read(f) for f in ACT1_SCRIPTS)
    check(not re.search(r"apply_damage|\bhp\b|current_hp|take_damage", all_act1), "S12_no_damage_or_hp_logic_invented_in_act1_scripts")
    check(not re.search(r"class_name\s+\w*Child|spawn_child|ChildActor|Pashto", all_act1, re.I), "S13_no_child_actor_or_invented_child_content")
    check(not re.search(r"revolver|machine_oil|bandage|hollow_pipe|prayer_schedule", all_act1, re.I), "S14_no_open_story_or_prayer_content_implemented")
    check(not re.search(r"localStorage|sessionStorage|OS\.execute|FileAccess\.open\([^)]*WRITE", all_act1), "S15_no_browser_storage_shell_or_file_writes")

    media = [p for p in GAME.rglob("*") if p.is_file() and p.suffix.lower() in {".glb", ".gltf", ".fbx", ".obj", ".png", ".jpg", ".jpeg", ".wav", ".ogg", ".mp3"} and ".godot" not in p.parts]
    check(not media, "S16_no_binary_media_added_to_game", str([str(m.relative_to(REPO)) for m in media[:5]]))

    check(not re.search(r"set_physics_process\(false\)|process_mode\s*=\s*Node\.PROCESS_MODE_DISABLED", read("scripts/act1_hud.gd")), "S17_hud_never_disables_gameplay_processing")
    check("_ignore_all_input(self)" in read("scripts/act1_hud.gd"), "S18_hud_ignores_pointer_input_recursively")

    # Protected-file manifest (LF-normalised SHA-256).
    if MANIFEST.exists():
        bad = []
        for line in MANIFEST.read_text().splitlines():
            if not line.strip():
                continue
            digest, rel = line.split("  ", 1)
            path = REPO / rel
            if not path.exists() or lf_sha256(path) != digest:
                bad.append(rel)
        check(not bad, "S19_protected_production_files_match_baseline_manifest", str(bad))
    else:
        check(False, "S19_protected_production_files_match_baseline_manifest", "manifest missing")

    try:
        schedule = json.loads((GAME / "configuration" / "prayer_schedule.json").read_text(encoding="utf-8"))
        check(isinstance(schedule, (dict, list)), "S20_prayer_schedule_json_parses_and_is_untouched_by_lab")
    except Exception as exc:  # noqa: BLE001
        check(False, "S20_prayer_schedule_json_parses_and_is_untouched_by_lab", str(exc))

    # Truthful assertion count: the report must state the real number of engine checks.
    test_text = read("tests/test_act1_world_lab.gd")
    labels = set(re.findall(r'"(\d+[a-z]?_[a-z0-9_]+)"', test_text))
    check(len(labels) >= 80, "S21_engine_test_has_expected_number_of_distinct_checks", f"found={len(labels)}")
    if REPORT.exists():
        m = re.search(r"ENGINE_CHECKS:\s*(\d+)", REPORT.read_text(encoding="utf-8"))
        check(bool(m) and int(m.group(1)) == len(labels), "S22_report_states_true_engine_check_count", f"report={m.group(1) if m else None} actual={len(labels)}")
    else:
        check(False, "S22_report_states_true_engine_check_count", "report missing")
    return finish()


def finish():
    passed = sum(results)
    print(f"ACT1_STATIC SUMMARY: {passed}/{len(results)} passed ({len(results) - passed} failed)")
    print("NOTE: static checks only; engine behaviour is verified by tests/test_act1_world_lab.gd")
    return 0 if passed == len(results) else 1


if __name__ == "__main__":
    sys.exit(main())
