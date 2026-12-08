# Gemini Response (RESPONSE_04_GEMINI_BATCH_G)
- URL: https://gemini.google.com/app/eeea81c99cb6834d?pli=1
- Blocks: 3

## Game/export_presets.cfg
Heading: `Game/export_presets.cfg`
```Ini, TOML
; NOTE: Android package/unique_name uses ".privatedev" instead of ".private"
; because "private" is a Java reserved keyword rejected by aapt2 / Gradle manifest validation.

[preset.0]

name="PRIVATE_DEV"
platform="Android"
runnable=true
advanced_options=false
dedicated_server=false
custom_features="private_dev"
export_filter="all_resources"
include_filter="configuration/*.json,*.json"
exclude_filter="tests/*,*.md"
export_path="../Builds/ns_private_dev.apk"
encryption_include_filters=""
encryption_exclude_filters=""
encrypt_pck=false
encrypt_directory=false

[preset.0.options]

custom_template/debug=""
custom_template/release=""
gradle_build/use_gradle_build=false
gradle_build/gradle_build_directory=""
gradle_build/android_source_template=""
gradle_build/compress_native_libraries=false
gradle_build/export_format=0
gradle_build/min_sdk=""
gradle_build/target_sdk=""
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=1
version/name="002a-v2"
package/unique_name="com.neighborhood.survival.privatedev"
package/name="NS Private Dev"
package/signed=true
package/app_category=2
package/retain_data_on_uninstall=false
package/exclude_from_recents=false
package/show_in_android_tv=false
package/show_in_app_library=true
package/show_as_launcher_app=false
launcher_icons/main_192x192=""
launcher_icons/adaptive_foreground_432x432=""
launcher_icons/adaptive_background_432x432=""
graphics/opengl_debug=false
xr_features/xr_mode=0
gesture/swipe_to_dismiss=false
screen/immersive_mode=true
screen/support_small=true
screen/support_normal=true
screen/support_large=true
screen/support_xlarge=true
user_data_backup/allow=false
command_line/extra_args=""
apk_expansion/enable=false
apk_expansion/SALT=""
apk_expansion/public_key=""
keystore/debug=""
keystore/debug_user=""
keystore/debug_password=""
keystore/release=""
keystore/release_user=""
keystore/release_password=""
permissions/custom_permissions=PackedStringArray()
permissions/access_checkin_properties=false
permissions/access_coarse_location=false
permissions/access_fine_location=false
permissions/access_location_extra_commands=false
permissions/access_mock_location=false
permissions/access_network_state=false
permissions/access_surface_flinger=false
permissions/access_wifi_state=false
permissions/account_manager=false
permissions/add_voicemail=false
permissions/authenticate_accounts=false
permissions/battery_stats=false
permissions/bind_accessibility_service=false
permissions/bind_appwidget=false
permissions/bind_device_admin=false
permissions/bind_input_method=false
permissions/bind_nfc_service=false
permissions/bind_notification_listener_service=false
permissions/bind_print_service=false
permissions/bind_remoteviews=false
permissions/bind_text_service=false
permissions/bind_vpn_service=false
permissions/bind_wallpaper=false
permissions/bluetooth=false
permissions/bluetooth_admin=false
permissions/bluetooth_privileged=false
permissions/brick=false
permissions/broadcast_package_removed=false
permissions/broadcast_sms=false
permissions/broadcast_sticky=false
permissions/broadcast_wap_push=false
permissions/call_phone=false
permissions/call_privileged=false
permissions/camera=false
permissions/capture_audio_output=false
permissions/capture_secure_video_output=false
permissions/capture_video_output=false
permissions/change_component_enabled_state=false
permissions/change_configuration=false
permissions/change_network_state=false
permissions/change_wifi_multicast_state=false
permissions/change_wifi_state=false
permissions/clear_app_cache=false
permissions/clear_app_user_data=false
permissions/control_location_updates=false
permissions/delete_cache_files=false
permissions/delete_packages=false
permissions/device_power=false
permissions/diagnostic=false
permissions/disable_keyguard=false
permissions/dump=false
permissions/expand_status_bar=false
permissions/factory_test=false
permissions/flashlight=false
permissions/force_back=false
permissions/get_accounts=false
permissions/get_package_size=false
permissions/get_tasks=false
permissions/get_top_activity_info=false
permissions/global_search=false
permissions/hardware_test=false
permissions/inject_events=false
permissions/install_location_provider=false
permissions/install_packages=false
permissions/install_shortcut=false
permissions/internal_system_window=false
permissions/internet=false
permissions/kill_background_processes=false
permissions/location_hardware=false
permissions/manage_accounts=false
permissions/manage_app_tokens=false
permissions/manage_documents=false
permissions/manage_external_storage=false
permissions/master_clear=false
permissions/media_content_control=false
permissions/modify_audio_settings=false
permissions/modify_phone_state=false
permissions/mount_format_filesystems=false
permissions/mount_unmount_filesystems=false
permissions/nfc=false
permissions/persistent_activity=false
permissions/post_notifications=false
permissions/process_outgoing_calls=false
permissions/read_calendar=false
permissions/read_call_log=false
permissions/read_contacts=false
permissions/read_external_storage=false
permissions/read_frame_buffer=false
permissions/read_history_bookmarks=false
permissions/read_input_state=false
permissions/read_logs=false
permissions/read_phone_state=false
permissions/read_profile=false
permissions/read_sms=false
permissions/read_social_stream=false
permissions/read_sync_settings=false
permissions/read_sync_stats=false
permissions/read_user_dictionary=false
permissions/reboot=false
permissions/receive_boot_completed=false
permissions/receive_mms=false
permissions/receive_sms=false
permissions/receive_wap_push=false
permissions/record_audio=false
permissions/reorder_tasks=false
permissions/restart_packages=false
permissions/send_respond_via_message=false
permissions/send_sms=false
permissions/set_activity_watcher=false
permissions/set_alarm=false
permissions/set_always_finish=false
permissions/set_animation_scale=false
permissions/set_debug_app=false
permissions/set_orientation=false
permissions/set_pointer_speed=false
permissions/set_preferred_applications=false
permissions/set_process_limit=false
permissions/set_time=false
permissions/set_time_zone=false
permissions/set_wallpaper=false
permissions/set_wallpaper_hints=false
permissions/signal_persistent_processes=false
permissions/status_bar=false
permissions/subscribed_feeds_read=false
permissions/subscribed_feeds_write=false
permissions/system_alert_window=false
permissions/transmit_ir=false
permissions/uninstall_shortcut=false
permissions/update_device_stats=false
permissions/use_credentials=false
permissions/use_sip=false
permissions/vibrate=false
permissions/wake_lock=false
permissions/write_apn_settings=false
permissions/write_calendar=false
permissions/write_call_log=false
permissions/write_contacts=false
permissions/write_external_storage=false
permissions/write_gservices=false
permissions/write_history_bookmarks=false
permissions/write_profile=false
permissions/write_secure_settings=false
permissions/write_settings=false
permissions/write_sms=false
permissions/write_social_stream=false
permissions/write_sync_settings=false
permissions/write_user_dictionary=false
```

## .github/workflows/build_android_private_dev.yml
Heading: `.github/workflows/build_android_private_dev.yml`
```YAML
name: Build Android PRIVATE_DEV APK

on:
  workflow_dispatch:
    inputs:
      ref:
        description: "Optional git ref (branch, tag, or commit SHA) to build"
        required: false
        default: ""
        type: string

permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

env:
  GODOT_VERSION: "4.3-stable"
  GODOT_TEMPLATE_DIR: "4.3.stable"
  ANDROID_SDK_ROOT: "/home/runner/android-sdk"
  CMDLINE_TOOLS_URL: "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip"
  EXPECTED_PACKAGE: "com.neighborhood.survival.privatedev"

jobs:
  build_android_private_dev:
    name: Build & Verify PRIVATE_DEV (arm64-v8a)
    runs-on: ubuntu-22.04
    timeout-minutes: 30

    steps:
      - name: Checkout repository
        uses: actions/checkout@11d5960a326750d5838078e36cf38b85af677262
        with:
          ref: ${{ inputs.ref || github.ref }}

      - name: Setup OpenJDK 17 (Temurin)
        uses: actions/setup-java@cf277c60eb2750d5838078e36cf38b85af677263
        with:
          java-version: "17"
          distribution: "temurin"

      - name: Cache Android SDK
        id: cache-android-sdk
        uses: actions/cache@0057852bfaa89a56745cba8c7296529d2fc39830
        with:
          path: ${{ env.ANDROID_SDK_ROOT }}
          key: android-sdk-34-bt34.0.0-ndk23.2.8568313-cmake3.10.2.4988404-v1

      - name: Install Android SDK components
        shell: bash
        run: |
          set -euo pipefail
          mkdir -p "${ANDROID_SDK_ROOT}/cmdline-tools"
          if [ ! -x "${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin/sdkmanager" ]; then
            TMP_TOOLS="$(mktemp -d)"
            curl -fsSL "${CMDLINE_TOOLS_URL}" -o "${TMP_TOOLS}/cmdline-tools.zip"
            unzip -q "${TMP_TOOLS}/cmdline-tools.zip" -d "${TMP_TOOLS}"
            rm -rf "${ANDROID_SDK_ROOT}/cmdline-tools/latest"
            mv "${TMP_TOOLS}/cmdline-tools" "${ANDROID_SDK_ROOT}/cmdline-tools/latest"
            rm -rf "${TMP_TOOLS}"
          fi
          SDKMANAGER="${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin/sdkmanager"
          yes | "${SDKMANAGER}" --sdk_root="${ANDROID_SDK_ROOT}" --licenses >/dev/null || true
          "${SDKMANAGER}" --sdk_root="${ANDROID_SDK_ROOT}" \
            "platform-tools" \
            "platforms;android-34" \
            "build-tools;34.0.0" \
            "ndk;23.2.8568313" \
            "cmake;3.10.2.4988404"
          echo "ANDROID_HOME=${ANDROID_SDK_ROOT}" >> "${GITHUB_ENV}"
          echo "${ANDROID_SDK_ROOT}/platform-tools" >> "${GITHUB_PATH}"
          echo "${ANDROID_SDK_ROOT}/build-tools/34.0.0" >> "${GITHUB_PATH}"

      - name: Cache Godot 4.3-stable binary and export templates
        id: cache-godot
        uses: actions/cache@0057852bfaa89a56745cba8c7296529d2fc39830
        with:
          path: |
            ~/.local/bin/godot
            ~/.local/share/godot/export_templates/4.3.stable
          key: godot-4.3-stable-linux-x86_64-templates-v1

      - name: Download & verify Godot 4.3-stable + export templates
        shell: bash
        run: |
          set -euo pipefail
          GODOT_BIN="${HOME}/.local/bin/godot"
          TEMPLATES_DIR="${HOME}/.local/share/godot/export_templates/${GODOT_TEMPLATE_DIR}"
          mkdir -p "${HOME}/.local/bin" "${TEMPLATES_DIR}"

          if [ ! -x "${GODOT_BIN}" ] || [ ! -f "${TEMPLATES_DIR}/android_debug.apk" ]; then
            BASE_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}"
            BIN_ZIP="Godot_v${GODOT_VERSION}_linux.x86_64.zip"
            TPL_TPZ="Godot_v${GODOT_VERSION}_export_templates.tpz"
            TMP_GD="$(mktemp -d)"
            trap 'rm -rf "${TMP_GD}"' EXIT

            curl -fsSL "${BASE_URL}/SHA512-SUMS.txt" -o "${TMP_GD}/SHA512-SUMS.txt"
            curl -fsSL "${BASE_URL}/${BIN_ZIP}" -o "${TMP_GD}/${BIN_ZIP}"
            curl -fsSL "${BASE_URL}/${TPL_TPZ}" -o "${TMP_GD}/${TPL_TPZ}"

            (
              cd "${TMP_GD}"
              grep -E "  (${BIN_ZIP}|${TPL_TPZ})$" SHA512-SUMS.txt > SHA512-CHECK.txt
              test "$(wc -l < SHA512-CHECK.txt)" -eq 2
              sha512sum -c SHA512-CHECK.txt
            )

            unzip -oq "${TMP_GD}/${BIN_ZIP}" -d "${TMP_GD}/bin"
            mv "${TMP_GD}/bin/Godot_v${GODOT_VERSION}_linux.x86_64" "${GODOT_BIN}"
            chmod +x "${GODOT_BIN}"

            unzip -oq "${TMP_GD}/${TPL_TPZ}" -d "${TMP_GD}/tpl"
            cp -R "${TMP_GD}/tpl/templates/." "${TEMPLATES_DIR}/"
          fi

          echo "${HOME}/.local/bin" >> "${GITHUB_PATH}"
          "${GODOT_BIN}" --version

      - name: Generate throwaway debug keystore & configure Godot editor settings
        shell: bash
        run: |
          set -euo pipefail
          KEYSTORE_PATH="${RUNNER_TEMP}/ns_private_dev_debug.keystore"
          rm -f "${KEYSTORE_PATH}"
          keytool -genkeypair \
            -keystore "${KEYSTORE_PATH}" \
            -storepass android \
            -alias androiddebugkey \
            -keypass android \
            -keyalg RSA \
            -keysize 2048 \
            -validity 10000 \
            -dname "CN=Android Debug,O=Neighborhood Survival,C=US"

          echo "GODOT_ANDROID_KEYSTORE_DEBUG_PATH=${KEYSTORE_PATH}" >> "${GITHUB_ENV}"
          echo "GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey" >> "${GITHUB_ENV}"
          echo "GODOT_ANDROID_KEYSTORE_DEBUG_PASS=android" >> "${GITHUB_ENV}"

          mkdir -p "${HOME}/.config/godot"
          cat > "${HOME}/.config/godot/editor_settings-4.3.tres" <<EOF
          [gd_resource type="EditorSettings" format=3]

          [resource]
          export/android/android_sdk_path = "${ANDROID_SDK_ROOT}"
          export/android/java_sdk_path = "${JAVA_HOME}"
          export/android/debug_keystore = "${KEYSTORE_PATH}"
          export/android/debug_keystore_user = "androiddebugkey"
          export/android/debug_keystore_pass = "android"
          EOF

      - name: Run repository, asset & decoupling guards
        shell: bash
        run: |
          set -euo pipefail

          echo "Guard 1: Ensure Docs/ is never tracked by git"
          TRACKED_DOCS="$(git ls-files Docs/)"
          if [ -n "${TRACKED_DOCS}" ]; then
            echo "::error::Docs/ contains tracked files: ${TRACKED_DOCS}"
            exit 1
          fi

          echo "Guard 2: Ensure Game/data and Game/docs do not exist"
          if [ -e "Game/data" ] || [ -e "Game/docs" ]; then
            echo "::error::Forbidden directory Game/data or Game/docs exists"
            exit 1
          fi

          echo "Guard 3: Ensure Game/ contains no raw binary media assets"
          BAD_ASSETS="$(find Game -path 'Game/.godot' -prune -o -type f \( \
            -iname '*.fbx' -o -iname '*.glb' -o -iname '*.gltf' -o -iname '*.obj' -o \
            -iname '*.png' -o -iname '*.jpg' -o -iname '*.wav' -o -iname '*.ogg' -o -iname '*.mp3' \
          \) -print)"
          if [ -n "${BAD_ASSETS}" ]; then
            echo "::error::Forbidden raw assets found in Game/: ${BAD_ASSETS}"
            exit 1
          fi

          echo "Guard 4: Ensure Game/scripts/player.gd has zero forbidden coupled identifiers"
          PLAYER_FILE="Game/scripts/player.gd"
          test -f "${PLAYER_FILE}"
          FORBIDDEN_TOKENS=(
            "TouchInput"
            "CameraRig"
            "Camera3D"
            "weapon"
            "chunk"
            "hitbox"
            "hurtbox"
            "damage"
            "enemy"
            "zombie"
            "inventory"
            "combat"
          )
          for token in "${FORBIDDEN_TOKENS[@]}"; do
            if grep -Fq "${token}" "${PLAYER_FILE}"; then
              echo "::error::Forbidden token '${token}' found in ${PLAYER_FILE}"
              exit 1
            fi
          done
          echo "All repository and decoupling guards passed."

      - name: Import project & run headless Godot 4.3 tests
        shell: bash
        run: |
          set -euo pipefail
          mkdir -p ci_logs

          echo "=== Godot Headless Import ==="
          godot --headless --path Game --import 2>&1 | tee ci_logs/import.log

          echo "=== Tuning Schema Test ==="
          godot --headless --path Game -s res://tests/tuning_schema_test.gd 2>&1 | tee ci_logs/tuning_schema_test.log

          echo "=== Headless Controller Suite ==="
          godot --headless --fixed-fps 60 --path Game -s res://tests/headless_test.gd 2>&1 | tee ci_logs/headless_test.log

      - name: Stamp build_info.json & export PRIVATE_DEV debug APK
        shell: bash
        run: |
          set -euo pipefail
          SHA7="${GITHUB_SHA::7}"
          BUILD_DATE="$(date -u +%Y-%m-%d)"
          VERSION_CODE="${GITHUB_RUN_NUMBER:-1}"
          APK_OUT="Builds/ns_private_dev_${SHA7}.apk"

          cat > Game/configuration/build_info.json <<EOF
          {
            "profile": "PRIVATE_DEV",
            "sha7": "${SHA7}",
            "run_id": "${GITHUB_RUN_ID}",
            "build_date": "${BUILD_DATE}"
          }
          EOF

          sed -i "s|^version/code=.*|version/code=${VERSION_CODE}|" Game/export_presets.cfg

          mkdir -p Builds
          godot --headless --path Game --export-debug "PRIVATE_DEV" "../${APK_OUT}" 2>&1 | tee ci_logs/export.log

          test -f "${APK_OUT}"
          echo "APK_PATH=${APK_OUT}" >> "${GITHUB_ENV}"

      - name: Verify APK manifest, ABI, signature, size & publish summary
        shell: bash
        run: |
          set -euo pipefail
          AAPT2="${ANDROID_SDK_ROOT}/build-tools/34.0.0/aapt2"
          APKSIGNER="${ANDROID_SDK_ROOT}/build-tools/34.0.0/apksigner"

          BADGING="$("${AAPT2}" dump badging "${APK_PATH}")"
          echo "${BADGING}" | tee ci_logs/aapt2_badging.log

          echo "Checking package name == ${EXPECTED_PACKAGE}"
          echo "${BADGING}" | grep -Fq "package: name='${EXPECTED_PACKAGE}'"

          echo "Checking native-code is arm64-v8a only"
          NATIVE_LINE="$(echo "${BADGING}" | grep '^native-code:' || true)"
          if [ "${NATIVE_LINE}" != "native-code: 'arm64-v8a'" ]; then
            echo "::error::Expected native-code: 'arm64-v8a' only, got: ${NATIVE_LINE}"
            exit 1
          fi

          echo "Checking zero unexpected uses-permission entries"
          PERMS="$(echo "${BADGING}" | grep '^uses-permission:' || true)"
          if [ -n "${PERMS}" ]; then
            echo "::error::Unexpected Android permissions present in PRIVATE_DEV APK: ${PERMS}"
            exit 1
          fi

          echo "Verifying debug APK signature with apksigner"
          "${APKSIGNER}" verify --verbose "${APK_PATH}" 2>&1 | tee ci_logs/apksigner.log

          SIZE_BYTES="$(stat -c%s "${APK_PATH}")"
          SIZE_MB="$(awk -v b="${SIZE_BYTES}" 'BEGIN { printf "%.2f", b / 1048576 }')"
          SHA256_VAL="$(sha256sum "${APK_PATH}" | awk '{print $1}')"

          WARN_LIMIT=$((150 * 1024 * 1024))
          FAIL_LIMIT=$((300 * 1024 * 1024))
          if [ "${SIZE_BYTES}" -gt "${FAIL_LIMIT}" ]; then
            echo "::error::APK size ${SIZE_MB} MB exceeds 300 MB hard limit"
            exit 1
          elif [ "${SIZE_BYTES}" -gt "${WARN_LIMIT}" ]; then
            echo "::warning::APK size ${SIZE_MB} MB exceeds 150 MB warning threshold"
          fi

          {
            echo "## PRIVATE_DEV Android APK Build Summary"
            echo ""
            echo "| Metric | Value |"
            echo "|---|---|"
            echo "| Profile | \`PRIVATE_DEV\` |"
            echo "| Package | \`${EXPECTED_PACKAGE}\` |"
            echo "| ABI | \`arm64-v8a\` |"
            echo "| APK File | \`${APK_PATH}\` |"
            echo "| Size | ${SIZE_MB} MB (${SIZE_BYTES} bytes) |"
            echo "| SHA-256 | \`${SHA256_VAL}\` |"
          } >> "${GITHUB_STEP_SUMMARY}"

      - name: Upload APK and CI test logs
        if: always()
        uses: actions/upload-artifact@ea165f8d65b6e75b540449e92b4886f43607fa02
        with:
          name: ns-private-dev-${{ github.sha }}
          path: |
            Builds/ns_private_dev_*.apk
            ci_logs/*.log
          retention-days: 3
          if-no-files-found: warn
```

## .gitignore
Heading: `.gitignore`
```Code snippet
# Local RE documentation (strictly untracked)
Docs/

# Private prototype & quarantine raw assets
Asset_Library/01_PRIVATE_PROTOTYPE/*
!Asset_Library/01_PRIVATE_PROTOTYPE/.gitkeep
Asset_Library/02_QUARANTINE_RAW/*
!Asset_Library/02_QUARANTINE_RAW/.gitkeep

# Build outputs & CI logs
Builds/*
!Builds/.gitkeep
ci_logs/

# Godot 4.3 local cache, Android build templates & generated runtime metadata
Game/.godot/
Game/android/
Game/configuration/build_info.json

# Keep export presets tracked for deterministic CI builds
!Game/export_presets.cfg

# Compiled packages & signing material
*.apk
*.aab
*.pck
*.keystore
*.jks

# OS & editor junk
.DS_Store
Thumbs.db
*.tmp
*.swp
*.log
```
