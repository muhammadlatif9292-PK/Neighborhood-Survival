# MICRO-BATCH G (3 FILES) — EXPORT PRESETS, GITHUB ACTIONS CI & .GITIGNORE

Completing `TASK_002A v2`, output ONLY the **3 COMPLETE files** below (`zero ... placeholders`):

1. `### Game/export_presets.cfg`:
   - Exact Godot `4.3` INI format (`[preset.0]` + `[preset.0.options]`):
   - `name="PRIVATE_DEV"`, `platform="Android"`, `runnable=true`, `custom_features="private_dev"`, `export_filter="all_resources"`, `include_filter="configuration/*.json,*.json"`, `exclude_filter="tests/*,*.md"`, `export_path="../Builds/ns_private_dev.apk"`.
   - `[preset.0.options]`: `gradle_build/use_gradle_build=false`, `architectures/armeabi-v7a=false`, `architectures/arm64-v8a=true`, `architectures/x86=false`, `architectures/x86_64=false`, `version/code=1`, `version/name="002a-v2"`, `package/unique_name="com.neighborhood.survival.private"`, `package/name="NS Private Dev"`, `package/signed=true`, `keystore/debug=""`, `keystore/debug_user=""`, `keystore/debug_password=""`, `keystore/release=""`, `keystore/release_user=""`, `keystore/release_password=""`, all runtime Android permissions (`permissions/*`) false. Add a concise comment/note if `.private` ever fails `aapt2` Java keyword validation -> fallback `.privatedev`.

2. `### .github/workflows/build_android_private_dev.yml`:
   - `workflow_dispatch` with optional `ref` input; `permissions: { contents: read }`; `timeout-minutes: 30`; `concurrency` cancelling duplicate runs; runner `ubuntu-22.04`.
   - Use **EXACTLY these verified commit SHAs** (`actions/*@v4`):
     - `actions/checkout@11d5960a326750d5838078e36cf38b85af677262`
     - `actions/setup-java@cf277c60eb25467037889841efdb72551f06f6c3`
     - `actions/cache@0057852bfaa89a56745cba8c7296529d2fc39830`
     - `actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02`
   - Setup Temurin OpenJDK 17 (`java-version: '17'`, `distribution: 'temurin'`).
   - Setup & cache Android SDK (`cmdline-tools`, `platform-tools`, `platforms;android-34`, `build-tools;34.0.0`, `ndk;23.2.8568313`, `cmake;3.10.2.4988404`) + cache/download Godot `4.3-stable`:
     - `https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip`
     - `https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz`
     - `SHA512-SUMS.txt` check before unzipping! Install templates to `~/.local/share/godot/export_templates/4.3.stable/`.
   - Write `~/.config/godot/editor_settings-4.3.tres` with `export/android/android_sdk_path` and `export/android/java_sdk_path`.
   - Generate throwaway debug keystore with `keytool` (`alias androiddebugkey`, `pass android`) and export `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `GODOT_ANDROID_KEYSTORE_DEBUG_USER`, `GODOT_ANDROID_KEYSTORE_DEBUG_PASS`.
   - Run mandatory guards:
     - Fail if `git ls-files Docs/` is non-empty.
     - Fail if `Game/data` or `Game/docs` exists.
     - Fail if `Game/` contains `*.fbx`, `*.glb`, `*.gltf`, `*.obj`, `*.png`, `*.jpg`, `*.wav`, `*.ogg`, `*.mp3`.
     - Fail if `Game/scripts/player.gd` contains forbidden strings (`TouchInput`, `CameraRig`, `Camera3D`, `weapon`, `chunk`, `hitbox`, `hurtbox`, `damage`, `enemy`, `zombie`, `inventory`, lowercase `"combat"`).
   - Run `godot --headless --path Game --import`, `godot --headless --path Game -s res://tests/tuning_schema_test.gd`, `godot --headless --fixed-fps 60 --path Game -s res://tests/headless_test.gd`.
   - Generate `Game/configuration/build_info.json` (`profile: "PRIVATE_DEV"`, `sha7`, `run_id`, `build_date`), update `version/code` dynamically for export or pass cleanly, run `godot --headless --path Game --export-debug "PRIVATE_DEV" ../Builds/ns_private_dev_${GITHUB_SHA::7}.apk`.
   - Verify built APK using Android `build-tools/34.0.0/aapt2 dump badging`: assert package name, `native-code: 'arm64-v8a'` only, no unexpected `uses-permission`, verify `apksigner verify` debug signature, warn > 150 MB / fail > 300 MB, write APK size & `sha256sum` to `$GITHUB_STEP_SUMMARY`, and upload `Builds/ns_private_dev_*.apk` + test logs (`retention-days: 3`).

3. `### .gitignore` (complete updated root `.gitignore` preserving `Docs/`, `Asset_Library/01_PRIVATE_PROTOTYPE/*`, `Asset_Library/02_QUARANTINE_RAW/*`, `Builds/*`, `Game/.godot/`, `Game/android/`, `Game/configuration/build_info.json`, `*.apk`, `*.aab`, `*.pck`, `*.keystore`, `*.jks`, and **allowing `Game/export_presets.cfg`**!).

Output ONLY these 3 complete files + exact local verification commands, zero placeholders.
