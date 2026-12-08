# RESPONSE 05 — ChatGPT Milestone 01 Evaluation & Phase 3 (TASK_002B) Guidance


# Neighborhood Survival — Milestone 01 review and TASK_002B kickoff

002A: Conditional PASS — ready for device validation
002B: Architecture approved in principle — specification needed
My assessment is based on the implementation and verification results you supplied, not a direct inspection of the branch or APK. I would distinguish three different kinds of success:
Code and architecture:
 reported PASS.
CI and automated testing:
 reported PASS.
Physical Android validation:
 still pending.
That distinction matters. The independent 
PASS_FOR_CI_AND_DEVICE
 verdict is encouraging, but the TECNO BG6 has not yet completed its physical-device acceptance tests.

## 1. Does TASK_002A satisfy Milestone 01 and G5?

Yes, based on the reported implementation, the architecture satisfies the intended Milestone 01 foundation. I would not ask Gemini to rewrite it.
The strongest decisions are:
Area
Assessment
Separate gameplay mode and locomotion state
Correct
Player independent from touch, camera and combat systems
Excellent separation
GameplayRouter as mediator
Appropriate
Independently controlled CameraRig
Correct
Dual-thumb touch input
Good foundation
External MovementConstraint
Good foundation for escape-mode constraints
Role-based visual and animation slots
Correct
Centralized tuning configuration
Good, subject to validation
Headless and schema tests
Strong
Performance and safe-area instrumentation
Valuable for device testing
The 100/100 automated jitter-swipe results and 50/50 summary are useful evidence, but they do not establish physical touchscreen reliability. The 50-swipe test must also be conducted on the actual phone.

### Merge recommendation

Hold merge until the device gate passes
I would require these remaining checks:
Remote GitHub Actions APK export succeeds from a clean checkout.
APK installs and launches on the TECNO BG6 without a crash.
Physical 50-swipe test passes, including simultaneous steering.
Camera behaviour is acceptable during rapid direction changes.
A continuous 10-minute test produces a performance report.
App pause/resume, screen rotation restrictions, safe-area layout and touch-state clearing work correctly.
Once these pass, merge 
task/002a-greybox-controller
 as the accepted controller foundation.
Do not add new features to 002A simply because we are waiting for device testing.
 Freeze it, test it and preserve its successful baseline.

## 2. TASK_002B — Recommended architecture

Proceed after 002A device gate
The scope should be 
one functioning escape-run prototype
, not the complete endless game. It should prove that authored chunks connect correctly, the player can steer freely, vaulting is reliable, and the player can request a transition into a fight encounter.
I recommend separating four responsibilities:
RunDirector
Chooses the next compatible chunk and controls difficulty progression.
ChunkManager
Places, streams, recycles and tracks the active environment segments.
VaultSensor
Finds and validates vault opportunities.
Player
Owns the actual vault movement and state transition.
GameplayRouter
Coordinates semantic input, movement constraints and the gated Fight transition.

### A. ChunkManager and RunDirector

Do not combine selection logic, level loading, player movement and enemy AI into one enormous manager.
ChunkDefinition — data for each segment
Each authored segment should have:
Field
Purpose
chunk_id
Stable identifier
scene
Segment scene
length_m
Target 40–60 m
entry_socket
Alignment point
exit_socket
Next segment alignment point
road_half_width
Available steering corridor
entry_profile
 / 
exit_profile
Compatibility
difficulty_rating
RunDirector selection
available_actions
Required movement capabilities
hazard_metadata
Obstacle positions and types
biome_id
Environment grouping
Use the existing 
escape.half_width = 7.0
 as the first test configuration, not a universal dimension for every future environment.
ChunkManager responsibilities
Align segment entry and exit sockets.
Maintain the current segment, two ahead and one behind as an initial TEST configuration.
Remove or recycle segments after the player has safely passed them.
Prevent missing resources and invalid segment transitions.
Request the next segment early enough to avoid visible loading pauses.
Never place hazards blindly at a segment boundary.
RunDirector responsibilities
Choose a compatible next segment.
Maintain deterministic seeded selection for reproducible tests.
Avoid recent repetition.
Adjust difficulty using authored ratings and available movement actions.
Have a defined fallback when no candidate is eligible.
I recommend eight initial authored chunks in one biome as a practical test collection. The Bible's eight-to-twelve-per-biome guidance remains a TEST target, not a demand to build a large environment immediately.
Pair validator — mandatory
Every permitted adjacent chunk pair must be checked for:
Correct entry/exit alignment and forward orientation.
Continuous road width and lateral steering clearance.
Compatible floor height, slope and collision geometry.
No obstacle or enemy spawn that becomes unavoidable at the seam.
Enough visible warning distance for the hardest intended encounter.
A valid continuation after the final hazard.
No incompatible movement requirement, such as demanding a vault when no vaultable obstacle exists.
At Standard's proposed 11 m/s and 0.9-second reaction window, the player travels approximately 9.9 m before accounting for additional response and movement time. I recommend a 
15 m minimum actionable warning distance as a starting TEST value
, with obstacle visibility ideally beginning at least 25 m ahead.
Do not treat these numbers as final until phone testing.
Important:
 the validator must test the whole obstacle sequence, not merely whether two chunk scenes physically join.
For testing, use fixed seeds and record the exact sequence selected. A run should be reproducible from its seed and starting configuration.

### B. VaultSensor — external detection, not movement

Keep external to Player.gd
I support DeepSeek's external 
VaultSensor.gd
 recommendation.
The sensor should detect and describe an available vault. It must not move the player or directly manipulate the player's locomotion state.
Use a dedicated 
VAULTABLE
 collision layer and an authored obstacle profile. Do not infer whether an obstacle is vaultable just because its mesh appears low enough.
Recommended detection stages:
Detect a candidate in the player's forward approach area.
Confirm that it is explicitly marked as vaultable.
Check approach distance, direction, grounded state and required speed.
Calculate the landing position and check that it has sufficient space.
Validate the full player collision volume along the proposed arc.
Return a valid, time-limited vault candidate to the gameplay coordination layer.
Godot's 
ShapeCast3D
 is appropriate for the swept-volume checks, although it is more computationally expensive than a raycast. Use it when approaching a candidate and validating an attempted vault, rather than running multiple expensive full-path checks continuously. 
A candidate should contain enough information for the player to execute the action:
Obstacle identifier.
Takeoff position.
Landing position and orientation.
Vault profile.
Required approach conditions.
Arc height and duration.
Candidate validity.
Revalidate the candidate immediately before starting. A stale candidate must be rejected.

### C. Player vaulting — deterministic and physics-controlled

The player remains the authority over locomotion.
I recommend:
Add 
VAULTING
 as a locomotion state, not a new gameplay mode.
Let the router deliver a valid vault request.
Let Player own the transition into and out of vaulting.
Preserve the existing movement-constraint mechanism.
Prevent normal steering or incompatible actions during the committed vault.
Restore the previous movement constraints afterward.
Handle an invalid or blocked vault safely rather than leaving the player suspended.
Deterministic arc
Use a defined start, endpoint, vertical arc height and duration. The character's gameplay movement should follow this trajectory using physics-safe movement and collision handling.
The animation is a visual layer. Do not depend on arbitrary animation root motion to determine the final landing location.
I suggest a 0.60-second vault as the initial TEST value at the existing 60 Hz physics rate, then tune it on the phone. The exact duration and arc height must be data-driven.
Godot's 
CharacterBody3D
 provides scripted character movement through 
move_and_slide()
 and 
move_and_collide()
, which is suitable for maintaining collision-aware movement under this design. 
One important gameplay distinction:
 a swipe should request a vault; it should not automatically make the player vault through an obstacle that the sensor has not validated. This gives us reliable, understandable controls.

### D. Fight transition trigger — interface now, combat later

The Fight button should be a gated action, not a premature weapon system.
It should only become available when the injected run-state information says all necessary conditions are met:
Condition
Required
Suitable weapon available
Yes
Ammunition available
Yes
Pursuit gap sufficient
Yes
Fight arena/transition point available
Yes
Player not vaulting, staggered or transitioning
Yes
Current gameplay mode permits the transition
Yes
The previously discussed pursuit-gap threshold of 15 m can be a configurable TEST value, not a hardcoded requirement.
TASK
_
002B should implement:
Eligibility state.
Fight button visibility and activation gate.
A request signal.
A short transition cue.
A small greybox Fight test arena.
A successful transition into that test arena.
A defined cancellation/failure response if the arena is unavailable.
It should not implement full combat, weapon inventory, loot economy or damage systems.
 Those belong in their later dedicated tasks. Use test-state injection to simulate weapon and ammunition availability.
Keep a return-to-run interface available in the design, but do not attempt seamless real-time conversion between an infinite course and combat arena yet.

## 3. Initial performance and pooling budgets for TECNO BG6

These are conservative 
starting test budgets
, not guaranteed hardware limits for the Mali-G57 MP1. We need to measure the actual device.
Godot's own documentation emphasizes measuring CPU, GPU, draw calls and memory, and warns that optimization results vary between hardware. 

### Suggested initial budgets

Resource
Starting budget
Notes
Target frame rate
30 FPS
33.3 ms per frame
Active chunk roots
4
Current + two ahead + one behind
Loaded next chunk
1
Preload only when needed
Recent chunk history
6
Apply when sufficient compatible chunks exist
Initial chunk collection
8
One biome
Active horde visuals
6–10
Introduce gradually
Fully simulated nearby pursuers
2–4
Remaining pursuers use simpler behaviour
Simultaneous transient effects
8
Initial test limit
Real-time shadow-casting lights
0 in Low preset
Prefer baked/static lighting
Visible draw calls
Aim below 100
Measure on actual hardware
Visible triangles
Begin around 100k–150k
Test geometry distribution, not just total
For this project, I would prioritize reducing expensive character animation, transparent overdraw, excessive materials and physics bodies before worrying about micro-optimizing simple GDScript.
Godot recommends baked lighting for lower-powered mobile devices and identifies MultiMesh as useful for repeated geometry such as grass and debris. However, MultiMesh has a shared visibility bound, so grouping objects that are spread too far apart can reduce its benefits. 

### Pooling recommendations

Pool:
Reusable obstacle instances.
Temporary VFX.
Projectiles when combat arrives.
Short-lived hazard objects.
Simple horde follower instances.
For chunk scenes, use a small bounded lifecycle rather than an unlimited pool.
My preferred approach is to retain only the necessary active segment instances, recycle their positions and data, and avoid repeated creation/destruction during normal running.
If background loading is needed, Godot's 
ResourceLoader.load_threaded_request()
 and its status API provide a way to load resources over multiple frames. Do not block the gameplay thread while waiting for a resource to finish loading. 
Do not add complicated pooling infrastructure before profiling demonstrates that it is needed.
 A simple four-slot segment system is preferable to a general-purpose object-pooling framework.

## 4. TASK_002B acceptance criteria

Claude should translate this section into precise testable requirements.
Component
Mandatory acceptance
ChunkDefinition
Every chunk has valid metadata, dimensions and compatible sockets
ChunkManager
Segments connect without visible gaps, overlaps or incorrect orientation
RunDirector
Deterministic selection with recorded seed and no immediate dead ends
Pair validator
Every eligible pair is checked; invalid connections are rejected
Chunk variety
No repeat within last six when the candidate pool permits it
Streaming
No visible loading hitch during normal segment changes
VaultSensor
Detects marked obstacles and rejects invalid/unmarked obstacles
Landing validation
Rejects insufficient landing space and blocked trajectories
Player vault
Fixed trajectory, reliable start/end states and collision handling
Animation
Visual vault animation follows gameplay movement, not vice versa
Fight trigger
Hidden or unavailable until all eligibility conditions are met
Fight transition
Valid request reaches a test arena exactly once
Recovery
Invalid transitions and cancelled vaults cannot leave stuck states
Performance
Sustained 30 FPS target on the TECNO, with measurements
Stability
No orphaned nodes, persistent input states or crashes

### Specific automated tests I would require

ChunkManager
50 fixed-seed route-generation tests.
At least 2 km of simulated progression across the test route.
Verify every transition against the validated compatibility graph.
Verify the same seed produces the same route.
Verify no eligible candidate pool becomes empty under the intended history rule.
Verify segment recycling leaves no orphaned nodes.
VaultSensor
20 valid vault-obstacle scenarios.
20 invalid scenarios: too high, too wide, blocked landing, unmarked obstacle, wrong approach direction.
Candidate expiration test.
Repeated candidate test while moving past the obstacle.
No false vault activation without an action request.
Player vaulting
50 repeated vaults with identical starting conditions.
Start and landing positions within 5 cm of the defined targets.
Fixed physics-driven duration within the configured tolerance.
No obstacle penetration, ceiling penetration or stuck locomotion state.
Correct recovery when a candidate becomes invalid.
Fight transition
Test each condition separately:
No weapon.
Zero ammunition.
Insufficient pursuit gap.
No available transition point.
Vault in progress.
Stagger in progress.
Valid weapon, ammunition and gap.
Only the last eligible combination should activate the transition. Confirm that double-tapping cannot trigger two transitions.

## 5. CC0 Asset_Library — greybox-to-prototype pipeline

My strong recommendation is to 
finish the first TASK
_
002B greybox with primitives before introducing external assets
.
That gives us a clean performance baseline. Then we add a small, controlled asset sample and compare its impact on the same phone.

### Recommended sources

Poly Haven
PBR materials, 3D props and HDRIs. Its published asset licence is CC0. 
ambientCG
Useful for brick, concrete, asphalt, plaster and other PBR materials. Published CC0 1.0. 
Kenney
Simple game props and prototype materials. Kenney states that its game assets are public-domain CC0; check the included license for each downloaded pack. 
Quaternius
Potential source for modular environments and characters, but inspect every individual pack licence. Some packs are CC0 while others use the Quaternius Asset License (QAL), which is not CC0. 
For the initial prototype, I would use:
Kenney for simple placeholder props.
Poly Haven and ambientCG for selected surfaces and materials.
Quaternius only when the particular pack explicitly identifies CC0 and includes its licence evidence.
Original Blender-made modular buildings for the visual identity later.
Do not assume that every asset from a publisher has the same licence. In particular, Quaternius's newer QAL terms should not be confused with CC0. 

### Engine-agnostic library structure

Plain text

### Asset validation checklist

Each asset should pass these stages before going into the game.
Stage
Required inspection
Source
Original download page and creator
Licence
Exact CC0 evidence and included licence file
Integrity
SHA-256 hash and file integrity
Preview
Thumbnail or contact sheet
Geometry
Polycount, dimensions, scale and origin
Materials
Texture references, UVs and material count
Performance
Texture size, transparency and geometry cost
Rigging
Skeleton, bone names, rest pose and animation compatibility
Collision
Simple game collision, separate from render mesh
Conversion
Preserve original; use normalized interchange files
Import
Clean test import into Godot 4.3
Device test
Verify actual Android performance when introduced
I recommend GLB/glTF as a common interchange format for suitable 3D models, while retaining each original download unchanged.
Important:
 a licence check and technical import check are two different approval gates. A model can be technically excellent but unsuitable to distribute, or licensed correctly but technically unusable.

### Minimal manifest fields

Use these columns:
asset_id, asset_name, category, creator, source_url, downloaded_date, original_filename, sha256, license_name, license_version, license_evidence_path, rights_status, file_format, polycount, dimensions, scale, materials, texture_sizes, rig_type, animation_roles, collision_status, import_status, intended_use, performance_test, reviewer_notes
Use status values such as:
CC0_VERIFIED
LICENSE_UNCLEAR
TECHNICAL_REVIEW
IMPORT_PASSED
DEVICE_PASSED
REJECTED
Keep the licence evidence even when attribution is not required. It protects the project from confusion later.

## 6. What I would give Claude for the TASK_002B specification

This is the proposed specification boundary.
TASK
_
002B — Escape Run Prototype
Scope approved for specification
Implement
ChunkDefinition data structure.
ChunkManager.
RunDirector with deterministic selection.
Automated chunk-pair validator.
External VaultSensor.
Player vault locomotion extension.
Constraint application and reliable restoration.
Fight eligibility and transition trigger.
Greybox test arena.
Automated and Android test reports.
Preserve
Existing Player/CameraRig/TouchInput separation.
GameplayRouter as mediator.
Existing tuning configuration and validation.
Existing private development build guards.
All still-open Game Bible decisions.
Do not implement yet
Full zombie combat AI.
Weapon inventory or economy.
Full horde attack system.
Story missions or campaign progression.
Final art, character rigs or animation packs.
Large procedural generation system.
Final Fight arena or seamless combat transitions.
My final verdict:
 TASK_002A is architecturally strong based on the supplied evidence. Hold its merge only for the actual Android build and playtest. Once that passes, branch TASK_002B from the accepted 002A commit and implement the four connected systems above in controlled micro-batches.
The most important protection for this game is that we do not let the endless-run feature become a separate controller or a separate game architecture. It must grow directly from the player foundation that we have just established.
