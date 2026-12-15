# RESPONSE 00 — ChatGPT Overnight & School-Hours Execution Strategy


# Overnight execution decision

My recommendation: Track 3 first, Track 1 second, Track 2 third, Track 4 last.
The objective is to let development continue without jeopardizing tomorrow's physical-device test or creating conflicts with the verified 002A baseline.
Execution priority
Recommended
1
Track 3 — Tooling and testing harness
Tonight
2
Track 1 — TASK
_
002B
Tonight + school
3
Track 2 — Core data contracts
School hours
4
Track 4 — TASK
_
003 pre-spec
Defer

## 1. Tonight — while the owner sleeps


### Step 0 — Freeze 002A absolutely

Before any agent starts:
Preserve 
e8e9c41
 as the frozen Milestone 01 baseline.
Create an identifiable Git tag, for example 
milestone-01-002a-e8e9c41
.
Verify the working tree is clean.
Record the commit hash and project tree.
Do not edit, reformat or regenerate files on 
task/002a-greybox-controller
.
The morning physical test must use the APK built from this exact baseline.

### Step 1 — Track 3A: Prepare the morning ADB harness

Highest immediate utility
Have Antigravity create a non-destructive PowerShell harness.
Expected deliverables:
verify_002a_device.ps1
BUILD_REPORT_002A_TEMPLATE.md
ADB connection and device information report.
APK installation and launch commands.
Logcat capture.
Perf CSV retrieval.
Swipe-test CSV retrieval.
Automatic build-report population.
Important requirements:
Default execution must be 
--dry-run
.
It must verify the connected device and package identifier before installation.
It must check whether CSV files actually exist before attempting retrieval.
Missing measurements must be reported as 
NOT_COLLECTED
, never as PASS.
It must preserve the raw logs and CSV files separately from the generated report.
One limitation: ADB-generated single-pointer swipes cannot fully substitute for real simultaneous two-thumb interaction. The physical 50-swipe test must still be performed by the owner.

### Step 2 — Track 1: Claude → DeepSeek → Gemini

Main product-development work
Tonight's sequence:
Claude produces the strict TASK_002B specification.
DeepSeek performs an adversarial architecture and test audit.
Gemini receives only the audited specification.
Gemini begins with the independent, low-risk components:
ChunkDefinition
Deterministic chunk-pair compatibility.
ChunkPairValidator
Automated compatibility tests.
These tasks can progress without changing the existing player or input architecture.
Do not start by rewriting Player.gd or GameplayRouter.
 Those changes depend on tomorrow's device test results.

### Step 3 — Track 3B: Asset validator

Have Antigravity prepare the offline Python validator in:
Studio_Pipeline/Asset_Library_Tools/
It should inspect GLB metadata, mesh geometry, dimensions, materials, texture sizes, animation metadata and audio properties.
The validator should:
Check the proposed 1 unit = 1 metre convention.
Report forward orientation against the proposed -Z convention.
Report polycount and texture-budget violations.
Detect missing texture references.
Require license evidence and a manually verified rights status.
Never modify original assets.
Important:
 the -Z convention should be documented as a proposed import convention. The validator should report and flag differences, not automatically rotate original assets.
A script cannot independently prove that an asset is CC0 just because its metadata says so.

## 2. Tomorrow — while the owner is at school

The morning phone result determines which TASK_002B work can safely proceed.
Morning branch decision
Path A — 002A passes
Continue TASK
_
002B implementation.
ChunkManager and RunDirector.
VaultSensor.
Player's deterministic vault integration.
Gated Fight transition.
Four automated test suites.
Headless Godot verification.
Remote APK build for 002B.
Path B — 002A fails
Protect the controller baseline and fix 002A first.
Antigravity diagnoses the actual failure.
Only the necessary 002A files are changed.
Gemini does not integrate vaulting into affected player/input/camera components.
Independent chunk data and validator work may continue.
Rebase or adapt TASK_002B only after the fix is verified.
My preferred 002B coding sequence after Path A:
Order
Component
Verification
1
ChunkDefinition and validator
All compatibility tests
2
ChunkManager
Segment alignment and recycling
3
RunDirector
Fixed-seed deterministic routes
4
VaultSensor
Valid and invalid obstacle scenarios
5
Player vault integration
Repeated vault and landing tests
6
Fight transition gate
Every eligibility condition tested
7
Integrated run
Continuous 2 km simulated progression

### Track 2 — Core contracts

This is useful parallel preparation, but it must remain a documentation and schema task initially.
Claude should define three independent contracts:
A. Prayer and time-of-day data
Include the approved 32-rak'ah sequence, prayer-period identifiers, wudu/tayammum state, safe-pocket references, rest/checkpoint state and save progression.
Preserve the approved rules: prayer has no combat buffs, no countdown, and a missed prayer is not a gameplay punishment.
Do not invent the remaining religious details. The recorded specification still leaves certain choices open. 
B. Non-harmable cameo contract
The contract must ensure:
Player weapons cannot target or damage protected cameos.
Auto-aim excludes them.
Projectile and explosion damage cannot harm them.
No injury, blood, knockdown or damage-state reactions are applied.
Weapon suppression behaves consistently when a protected character obstructs the firing line.
This should be a reusable safety rule, not individual exceptions scattered throughout weapon scripts.
C. Subtitle contract
Pashto audio with English subtitles:
Stable line and speaker IDs.
Audio resource reference.
Trigger and emotion metadata.
Approved English translation.
Two-line maximum.
Display settings for size, speaker colour and background opacity.
Do not generate or invent children's dialogue and translations. Those must come from the approved recordings and translations.
Store these as draft contracts outside the runtime game until their implementation task is authorized.

### Track 4 — TASK_003 pre-spec

Defer full specification
TASK_003 depends on the final player and Fight transition interfaces produced by TASK_002B.
Claude may prepare a short dependency map covering:
Melee attack interface.
Weapon firing and hit resolution.
Damage events.
Hit-stop and directional reactions.
Decal and effect pooling.
Encounter arena lifecycle.
Basic zombie/enemy archetype slots.
But do not freeze combat APIs while the 002B interfaces are still changing. Do not let Gemini start TASK_003 implementation during this phase.

## 3. Strict isolation rules

These are mandatory.
Area
Rule
002A
Frozen at 
e8e9c41
 until morning acceptance
002B
Separate branch 
task/002b-escape-run-chunks
Tooling
Separate branch 
tooling/002a-device-harness
Asset validator
Separate directory under 
Studio_Pipeline
Track 2
Draft contracts outside 
Game/
Track 4
Documentation only
Git merges
Owner approval required
APK installation
Only after owner authorizes it

### Specific protection for tuning.json

Although tuning namespaces help, separate keys do not guarantee conflict-free Git merges.
Enforce these rules:
Morning phone fixes may change only relevant existing 
touch.*
 and 
camera.*
 values unless a structural defect is discovered.
TASK_002B may introduce only its own 
escape.*
 and 
vault.*
 settings.
No global JSON formatting or key reordering.
Revalidate the full tuning schema after every merge or rebase.
Also:
Do not change Project.godot or renderer configuration as part of TASK_002B.
Do not replace the autoload architecture.
Do not change the meaning of existing input actions.
Do not let an agent merge its own branch.
Keep one implementation agent working in the repository at a time.
Each micro-batch must produce a separate commit and verification report.
Important:
 if morning testing requires a change to a shared controller interface, stop and reconcile that interface before integrating vaulting. Do not blindly cherry-pick TASK_002B onto a changed 002A.

## 4. Strict STOP list

These tasks must not happen overnight or during school hours:
Do not compromise the morning milestone
No modifications to frozen 002A.
No automatic installation or device manipulation while the owner is absent.
No merges to the main development branch.
No public or shared APK generation.
No release keystore creation.
No changes to unresolved Game Bible decisions.
No invented prayer details, story truths, character backgrounds or religious content.
No full combat implementation inside TASK_002B.
No mass conversion or overwriting of original assets.
No unverified external assets entering a SHARE build.

## 5. The operating rule for every autonomous agent

Every task must finish with:
Files changed.
Commit hash.
Commands executed.
Actual test results.
Failed or skipped tests.
Known limitations.
Whether it is safe to continue to the next micro-batch.
A failed acceptance test means STOP and report. Never silently skip it to keep the pipeline moving.
Final priority:
 prepare the morning harness, audit and begin the isolated TASK_002B foundation, then prepare the independent asset tooling. Move into the full vaulting integration only after the owner confirms the 002A phone result.
The aim is to let work progress while preserving the last verified build—not to maximize the number of files agents produce overnight.
