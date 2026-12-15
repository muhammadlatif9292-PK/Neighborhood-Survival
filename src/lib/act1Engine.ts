export type Act1Zone = 'bedroom' | 'street';

export type WeaponState = 'FISTS' | 'JAMMED_REVOLVER' | 'WORKING_REVOLVER';

export type ZombieState = 'IDLE' | 'CHASE' | 'ATTACK' | 'DEAD';

export type NarrativeStage =
  | 'BEDROOM'
  | 'STREET_FISTS'
  | 'ESCAPE_ALERT'
  | 'REVOLVER_JAMMED'
  | 'CHASE_KID_FOR_OIL'
  | 'FIX_REVOLVER'
  | 'SHOOT_ZOMBIES'
  | 'ACT1_CLEARED'
  | 'DOWNED';

export interface Act1Event {
  type:
    | 'door_opened'
    | 'fist_swing'
    | 'zombie_hit'
    | 'zombie_dead'
    | 'player_hit'
    | 'escape_alert'
    | 'revolver_picked_up'
    | 'revolver_jammed_click'
    | 'kid_banter'
    | 'kid_hop'
    | 'oil_obtained'
    | 'revolver_fixed'
    | 'revolver_shot'
    | 'act1_cleared'
    | 'player_downed';
  x?: number;
  z?: number;
  text?: string;
  targetId?: string;
}

export interface ZombieEntity {
  id: string;
  x: number;
  z: number;
  yaw: number;
  hp: number;
  maxHp: number;
  state: ZombieState;
  stateTimer: number;
  attackCooldown: number;
  strikeEmitted: boolean;
  hitFlashTimer: number;
  knockbackVx: number;
  knockbackVz: number;
  /** Narrative invariant: zombies strictly target the player and never the Kid NPC */
  ignoresKidNpc: true;
}

export interface KidNpcEntity {
  x: number;
  z: number;
  yaw: number;
  hasOil: boolean;
  evasionCount: number;
  isHopping: boolean;
  hopTargetX: number;
  hopTargetZ: number;
  greeted: boolean;
  protectedFromCombat: true;
}

export interface RevolverPickupEntity {
  x: number;
  z: number;
  collected: boolean;
}

export interface RubbleObstacle {
  x: number;
  z: number;
  w: number;
  h: number;
  d: number;
  rotY: number;
  isBrick: boolean;
}

export interface Act1Input {
  moveX: number;
  moveZ: number;
}

export interface Act1State {
  zone: Act1Zone;
  stage: NarrativeStage;
  elapsedTime: number;
  player: {
    x: number;
    z: number;
    yaw: number;
    hp: number;
    maxHp: number;
    invulnTimer: number;
    attackCooldown: number;
    attackAnimTimer: number;
    lastAttackType: WeaponState;
    knockbackVx: number;
    knockbackVz: number;
    weapon: WeaponState;
    hasMachineOil: boolean;
    ammo: number;
    maxAmmo: number;
    escapeAlertActive: boolean;
    escapeTriggeredOnce: boolean;
  };
  zombies: ZombieEntity[];
  kid: KidNpcEntity;
  revolverPickup: RevolverPickupEntity;
  rubble: RubbleObstacle[];
  objective: string;
  banterText: string;
  banterTimer: number;
  interactPrompt: string | null;
  canFixRevolver: boolean;
  shotsFired: number;
  zombiesDefeated: number;
  lastShotOrigin: { x: number; z: number } | null;
  lastShotEnd: { x: number; z: number } | null;
  shotTracerTimer: number;
}

export const ACT1_CONSTANTS = {
  MAX_HP: 100,
  LOW_HP_THRESHOLD: 35,
  PLAYER_SPEED: 4.8,
  PLAYER_INVULN_S: 0.55,
  FIST_DAMAGE: 18,
  FIST_RANGE: 2.25,
  FIST_COOLDOWN: 0.42,
  REVOLVER_DAMAGE: 65,
  REVOLVER_RANGE: 18.0,
  REVOLVER_COOLDOWN: 0.55,
  PROTOTYPE_MAX_AMMO: 3,
  ZOMBIE_MAX_HP: 60,
  ZOMBIE_DETECT_RANGE: 13.5,
  ZOMBIE_ATTACK_RANGE: 1.7,
  ZOMBIE_CHASE_SPEED: 2.1,
  ZOMBIE_ATTACK_WINDUP: 0.45,
  ZOMBIE_ATTACK_COOLDOWN: 1.15,
  ZOMBIE_DAMAGE: 24,
  KID_INTERACT_RANGE: 2.5,
  KID_HOP_SPEED: 4.8,
  KID_EVASION_HOPS: 2,
  PICKUP_RANGE: 2.0,
  DOOR_TRIGGER_X: 0,
  DOOR_TRIGGER_Z: -1.85,
  DOOR_TRIGGER_RADIUS: 1.05,
} as const;

export const KID_BANTER_LINES = [
  "Hehe! No way, big bro — this shiny Machine Oil is MY treasure!",
  "Too slow! Even those grumpy zombies walk faster — and they don't even look at me!",
  "Okay, okay! Fine, take the slippery juice! Fix that rusty clicker already!",
] as const;

function createDeterministicRubble(): RubbleObstacle[] {
  const layout: Array<[number, number, number, number, number, number, boolean]> = [
    [-3.1, -4.2, 1.0, 0.55, 0.9, 0.4, false],
    [3.2, -5.1, 0.9, 0.65, 1.1, 1.2, true],
    [-3.4, -7.8, 1.2, 0.72, 0.85, 2.1, true],
    [3.5, -8.6, 0.85, 0.48, 1.2, 0.8, false],
    [-2.9, -11.4, 1.1, 0.62, 0.95, 1.7, false],
    [3.6, -12.2, 1.15, 0.82, 1.0, 2.6, true],
    [-3.3, -14.8, 0.95, 0.58, 1.15, 0.3, false],
    [3.1, -15.9, 1.25, 0.74, 0.9, 1.9, true],
    [-2.8, -17.9, 1.1, 0.64, 1.1, 0.9, false],
    [2.7, -18.2, 1.0, 0.52, 0.95, 2.4, false],
  ];
  return layout.map(([x, z, w, h, d, rotY, isBrick]) => ({ x, z, w, h, d, rotY, isBrick }));
}

function createStreetZombies(): ZombieEntity[] {
  const spawns: Array<[string, number, number]> = [
    ['zombie_01', -1.8, -6.8],
    ['zombie_02', 1.9, -8.8],
    ['zombie_03', -0.7, -15.4],
  ];
  return spawns.map(([id, x, z]) => ({
    id,
    x,
    z,
    yaw: 0,
    hp: ACT1_CONSTANTS.ZOMBIE_MAX_HP,
    maxHp: ACT1_CONSTANTS.ZOMBIE_MAX_HP,
    state: 'IDLE',
    stateTimer: 0,
    attackCooldown: 0,
    strikeEmitted: false,
    hitFlashTimer: 0,
    knockbackVx: 0,
    knockbackVz: 0,
    ignoresKidNpc: true,
  }));
}

export function createInitialAct1State(startZone: Act1Zone = 'bedroom'): Act1State {
  const state: Act1State = {
    zone: 'bedroom',
    stage: 'BEDROOM',
    elapsedTime: 0,
    player: {
      x: 0,
      z: 1.1,
      yaw: 0, // facing -Z toward front door
      hp: ACT1_CONSTANTS.MAX_HP,
      maxHp: ACT1_CONSTANTS.MAX_HP,
      invulnTimer: 0,
      attackCooldown: 0,
      attackAnimTimer: 0,
      lastAttackType: 'FISTS',
      knockbackVx: 0,
      knockbackVz: 0,
      weapon: 'FISTS',
      hasMachineOil: false,
      ammo: 0,
      maxAmmo: ACT1_CONSTANTS.PROTOTYPE_MAX_AMMO,
      escapeAlertActive: false,
      escapeTriggeredOnce: false,
    },
    zombies: [],
    kid: {
      x: 2.15,
      z: -13.2,
      yaw: Math.PI * 0.85,
      hasOil: true,
      evasionCount: 0,
      isHopping: false,
      hopTargetX: 2.15,
      hopTargetZ: -13.2,
      greeted: false,
      protectedFromCombat: true,
    },
    revolverPickup: {
      x: 0.45,
      z: -11.2,
      collected: false,
    },
    rubble: createDeterministicRubble(),
    objective: 'Walk forward through the front door to step onto the Fajr street.',
    banterText: '',
    banterTimer: 0,
    interactPrompt: null,
    canFixRevolver: false,
    shotsFired: 0,
    zombiesDefeated: 0,
    lastShotOrigin: null,
    lastShotEnd: null,
    shotTracerTimer: 0,
  };

  if (startZone === 'street') {
    enterStreet(state);
  }

  return state;
}

export function enterStreet(state: Act1State): Act1Event[] {
  const events: Act1Event[] = [];
  state.zone = 'street';
  state.stage = 'STREET_FISTS';
  state.player.x = 0;
  state.player.z = -1.2;
  state.player.yaw = 0;
  state.player.hp = ACT1_CONSTANTS.MAX_HP;
  state.player.invulnTimer = 0;
  state.player.attackCooldown = 0;
  state.player.knockbackVx = 0;
  state.player.knockbackVz = 0;
  state.player.weapon = 'FISTS';
  state.player.hasMachineOil = false;
  state.player.ammo = 0;
  state.player.escapeAlertActive = false;
  state.player.escapeTriggeredOnce = false;
  state.zombies = createStreetZombies();
  state.kid = {
    x: 2.15,
    z: -13.2,
    yaw: Math.PI * 0.85,
    hasOil: true,
    evasionCount: 0,
    isHopping: false,
    hopTargetX: 2.15,
    hopTargetZ: -13.2,
    greeted: false,
    protectedFromCombat: true,
  };
  state.revolverPickup = {
    x: 0.45,
    z: -11.2,
    collected: false,
  };
  state.objective = 'Infected approaching! Fight with FISTS — watch your health!';
  state.banterText = 'The street is ruined and shrouded in grey fog... stay alert.';
  state.banterTimer = 4.0;
  state.interactPrompt = null;
  state.canFixRevolver = false;
  state.shotsFired = 0;
  state.zombiesDefeated = 0;
  events.push({ type: 'door_opened', x: 0, z: -1.2 });
  return events;
}

function clamp(v: number, lo: number, hi: number): number {
  return v < lo ? lo : v > hi ? hi : v;
}

function dist2D(ax: number, az: number, bx: number, bz: number): number {
  return Math.hypot(bx - ax, bz - az);
}

function lerpAngle(current: number, target: number, alpha: number): number {
  let diff = target - current;
  while (diff > Math.PI) diff -= Math.PI * 2;
  while (diff < -Math.PI) diff += Math.PI * 2;
  return current + diff * alpha;
}

function forwardFromYaw(yaw: number): { fx: number; fz: number } {
  return { fx: -Math.sin(yaw), fz: -Math.cos(yaw) };
}

export function applyPlayerDamage(
  state: Act1State,
  damage: number,
  kbX: number,
  kbZ: number
): Act1Event[] {
  const events: Act1Event[] = [];
  if (
    state.zone !== 'street' ||
    state.stage === 'DOWNED' ||
    state.stage === 'ACT1_CLEARED' ||
    state.player.invulnTimer > 0 ||
    damage <= 0
  ) {
    return events;
  }

  state.player.hp = Math.max(0, state.player.hp - damage);
  state.player.invulnTimer = ACT1_CONSTANTS.PLAYER_INVULN_S;
  const kbLen = Math.hypot(kbX, kbZ);
  if (kbLen > 0.001) {
    state.player.knockbackVx = (kbX / kbLen) * 4.2;
    state.player.knockbackVz = (kbZ / kbLen) * 4.2;
  }
  events.push({ type: 'player_hit', x: state.player.x, z: state.player.z });

  if (
    !state.player.escapeTriggeredOnce &&
    state.player.hp <= ACT1_CONSTANTS.LOW_HP_THRESHOLD &&
    state.player.hp > 0
  ) {
    state.player.escapeTriggeredOnce = true;
    state.player.escapeAlertActive = true;
    if (state.stage === 'STREET_FISTS') {
      state.stage = 'ESCAPE_ALERT';
    }
    state.objective = 'ESCAPE! Break away down the street toward the kid and rusted revolver!';
    events.push({ type: 'escape_alert', x: state.player.x, z: state.player.z });
  }

  if (state.player.hp <= 0) {
    state.stage = 'DOWNED';
    state.player.escapeAlertActive = false;
    state.objective = 'Hamad was overwhelmed. Press Restart to try the street again.';
    events.push({ type: 'player_downed', x: state.player.x, z: state.player.z });
  }

  return events;
}

export function triggerPrimaryAction(state: Act1State): Act1Event[] {
  const events: Act1Event[] = [];
  if (state.zone !== 'street' || state.stage === 'DOWNED' || state.stage === 'ACT1_CLEARED') {
    return events;
  }
  if (state.player.attackCooldown > 0) {
    return events;
  }

  const { fx, fz } = forwardFromYaw(state.player.yaw);

  if (state.player.weapon === 'FISTS') {
    state.player.attackCooldown = ACT1_CONSTANTS.FIST_COOLDOWN;
    state.player.attackAnimTimer = 0.24;
    state.player.lastAttackType = 'FISTS';
    events.push({ type: 'fist_swing', x: state.player.x, z: state.player.z });

    // Kid NPC is strictly immune (never in target loop).
    for (const z of state.zombies) {
      if (z.state === 'DEAD') continue;
      const dx = z.x - state.player.x;
      const dz = z.z - state.player.z;
      const d = Math.hypot(dx, dz);
      if (d > ACT1_CONSTANTS.FIST_RANGE) continue;
      const nx = d > 0.001 ? dx / d : fx;
      const nz = d > 0.001 ? dz / d : fz;
      const dot = fx * nx + fz * nz;
      if (d > 0.55 && dot < 0.2) continue;

      damageZombie(state, z, ACT1_CONSTANTS.FIST_DAMAGE, nx, nz, events);
    }
    return events;
  }

  if (state.player.weapon === 'JAMMED_REVOLVER') {
    state.player.attackCooldown = 0.35;
    state.player.attackAnimTimer = 0.16;
    state.player.lastAttackType = 'JAMMED_REVOLVER';
    if (state.stage === 'REVOLVER_JAMMED') {
      state.stage = 'CHASE_KID_FOR_OIL';
    }
    state.banterText = '*CLICK!* JAMMED! Chase the kid holding the Machine Oil bottle!';
    state.banterTimer = 4.2;
    state.objective = 'Revolver JAMMED! Chase the Kid NPC and press [E] to get the Machine Oil!';
    events.push({ type: 'revolver_jammed_click', x: state.player.x, z: state.player.z });
    return events;
  }

  // WORKING_REVOLVER
  if (state.player.ammo <= 0) {
    state.player.weapon = 'FISTS';
    state.player.attackCooldown = 0.25;
    state.banterText = 'Revolver empty! Back to fists!';
    state.banterTimer = 3.0;
    return events;
  }

  state.player.attackCooldown = ACT1_CONSTANTS.REVOLVER_COOLDOWN;
  state.player.attackAnimTimer = 0.22;
  state.player.lastAttackType = 'WORKING_REVOLVER';
  state.player.ammo -= 1;
  state.shotsFired += 1;

  // Find closest live zombie in forward cone (Kid is completely immune).
  let bestTarget: ZombieEntity | null = null;
  let bestDist = ACT1_CONSTANTS.REVOLVER_RANGE + 1;
  let bestDirX = fx;
  let bestDirZ = fz;

  for (const z of state.zombies) {
    if (z.state === 'DEAD') continue;
    const dx = z.x - state.player.x;
    const dz = z.z - state.player.z;
    const d = Math.hypot(dx, dz);
    if (d > ACT1_CONSTANTS.REVOLVER_RANGE || d < 0.05) continue;
    const nx = dx / d;
    const nz = dz / d;
    const dot = fx * nx + fz * nz;
    if (dot < 0.62) continue;
    if (d < bestDist) {
      bestDist = d;
      bestTarget = z;
      bestDirX = nx;
      bestDirZ = nz;
    }
  }

  state.lastShotOrigin = { x: state.player.x + fx * 0.45, z: state.player.z + fz * 0.45 };
  if (bestTarget) {
    state.lastShotEnd = { x: bestTarget.x, z: bestTarget.z };
    damageZombie(state, bestTarget, ACT1_CONSTANTS.REVOLVER_DAMAGE, bestDirX, bestDirZ, events);
  } else {
    state.lastShotEnd = {
      x: state.player.x + fx * 10,
      z: state.player.z + fz * 10,
    };
  }
  state.shotTracerTimer = 0.14;
  events.push({ type: 'revolver_shot', x: state.player.x, z: state.player.z });

  const anyZombiesAlive = state.zombies.some((z) => z.state !== 'DEAD');
  if (state.player.ammo <= 0 && anyZombiesAlive) {
    state.banterText = 'Last round fired! Switching to fists if any are left.';
    state.banterTimer = 3.2;
  }

  return events;
}

function damageZombie(
  state: Act1State,
  z: ZombieEntity,
  damage: number,
  dirX: number,
  dirZ: number,
  events: Act1Event[]
): void {
  z.hp = Math.max(0, z.hp - damage);
  z.hitFlashTimer = 0.16;
  z.knockbackVx = dirX * 5.2;
  z.knockbackVz = dirZ * 5.2;
  events.push({ type: 'zombie_hit', x: z.x, z: z.z, targetId: z.id });

  if (z.hp <= 0) {
    z.state = 'DEAD';
    z.stateTimer = 0;
    z.knockbackVx = 0;
    z.knockbackVz = 0;
    state.zombiesDefeated += 1;
    events.push({ type: 'zombie_dead', x: z.x, z: z.z, targetId: z.id });

    const remaining = state.zombies.filter((item) => item.state !== 'DEAD').length;
    if (remaining === 0 && state.stage !== 'ACT1_CLEARED') {
      state.stage = 'ACT1_CLEARED';
      state.player.escapeAlertActive = false;
      state.objective = 'Street cleared! Hamad survived the first wave.';
      state.banterText = "Kid: WHOA! You actually fixed it! Okay, now we're teammates!";
      state.banterTimer = 6.0;
      events.push({ type: 'act1_cleared', x: state.player.x, z: state.player.z });
    }
  }
}

export function triggerInteract(state: Act1State): Act1Event[] {
  const events: Act1Event[] = [];
  if (state.stage === 'DOWNED' || state.stage === 'ACT1_CLEARED') {
    return events;
  }

  if (state.zone === 'bedroom') {
    const dDoor = dist2D(
      state.player.x,
      state.player.z,
      ACT1_CONSTANTS.DOOR_TRIGGER_X,
      ACT1_CONSTANTS.DOOR_TRIGGER_Z
    );
    if (dDoor <= 1.65) {
      return enterStreet(state);
    }
    return events;
  }

  // 1. Check rusted revolver pickup
  if (!state.revolverPickup.collected) {
    const dRev = dist2D(
      state.player.x,
      state.player.z,
      state.revolverPickup.x,
      state.revolverPickup.z
    );
    if (dRev <= ACT1_CONSTANTS.PICKUP_RANGE + 0.55) {
      state.revolverPickup.collected = true;
      state.player.weapon = 'JAMMED_REVOLVER';
      state.player.ammo = 0;
      state.stage = 'REVOLVER_JAMMED';
      state.objective = 'Rusted Revolver picked up! Try firing [Space] or chase the Kid for Machine Oil!';
      state.banterText = 'The revolver cylinder is rusted stiff! It needs oil.';
      state.banterTimer = 4.2;
      events.push({
        type: 'revolver_picked_up',
        x: state.revolverPickup.x,
        z: state.revolverPickup.z,
      });
      refreshDerivedFlags(state);
      return events;
    }
  }

  // 2. Check Kid NPC interaction for Machine Oil
  if (state.kid.hasOil) {
    const dKid = dist2D(state.player.x, state.player.z, state.kid.x, state.kid.z);
    if (dKid <= ACT1_CONSTANTS.KID_INTERACT_RANGE + 0.65) {
      if (state.player.weapon !== 'JAMMED_REVOLVER') {
        const line =
          "Kid: Whoa, look at that rusty revolver on the ground! Grab it first — I'm keeping my oil!";
        state.banterText = line;
        state.banterTimer = 4.2;
        events.push({ type: 'kid_banter', x: state.kid.x, z: state.kid.z, text: line });
        return events;
      }

      if (state.kid.evasionCount < ACT1_CONSTANTS.KID_EVASION_HOPS) {
        const line = `Kid: ${KID_BANTER_LINES[state.kid.evasionCount]}`;
        state.banterText = line;
        state.banterTimer = 4.5;
        state.kid.evasionCount += 1;
        state.stage = 'CHASE_KID_FOR_OIL';

        // Hop playfully away within street bounds
        let awayX = state.kid.x - state.player.x;
        let awayZ = state.kid.z - state.player.z;
        const len = Math.hypot(awayX, awayZ);
        if (len < 0.01) {
          awayX = 1;
          awayZ = -1;
        } else {
          awayX /= len;
          awayZ /= len;
        }
        const side = state.kid.evasionCount % 2 === 1 ? 1 : -1;
        const latX = -awayZ * side;
        const latZ = awayX * side;
        state.kid.hopTargetX = clamp(state.kid.x + awayX * 2.8 + latX * 2.2, -3.5, 3.5);
        state.kid.hopTargetZ = clamp(state.kid.z + awayZ * 2.8 + latZ * 2.2, -17.5, -5.5);
        state.kid.isHopping = true;

        state.objective = `Chase the Kid NPC (${state.kid.evasionCount}/${ACT1_CONSTANTS.KID_EVASION_HOPS} dodges) to get the Machine Oil!`;
        events.push({ type: 'kid_banter', x: state.kid.x, z: state.kid.z, text: line });
        events.push({ type: 'kid_hop', x: state.kid.hopTargetX, z: state.kid.hopTargetZ });
        return events;
      }

      // 3rd interaction -> Kid hands over Machine Oil
      state.kid.hasOil = false;
      state.player.hasMachineOil = true;
      state.stage = 'FIX_REVOLVER';
      const finalLine = `Kid: ${KID_BANTER_LINES[2]}`;
      state.banterText = finalLine;
      state.banterTimer = 4.5;
      state.objective = 'Machine Oil obtained! Press [F] or click FIX WITH OIL to free the revolver!';
      events.push({ type: 'kid_banter', x: state.kid.x, z: state.kid.z, text: finalLine });
      events.push({ type: 'oil_obtained', x: state.kid.x, z: state.kid.z });
      refreshDerivedFlags(state);
      return events;
    }
  }

  return events;
}

export function triggerFixRevolver(state: Act1State): Act1Event[] {
  const events: Act1Event[] = [];
  if (
    state.zone !== 'street' ||
    state.stage === 'DOWNED' ||
    state.player.weapon !== 'JAMMED_REVOLVER' ||
    !state.player.hasMachineOil
  ) {
    return events;
  }

  // Fictional simplified machine-oil maintenance step
  state.player.weapon = 'WORKING_REVOLVER';
  state.player.ammo = state.player.maxAmmo;
  state.player.escapeAlertActive = false;
  state.stage = 'SHOOT_ZOMBIES';
  state.objective = `Revolver freed (${state.player.ammo} rounds)! Aim and press [Space] to defeat the zombies!`;
  state.banterText = 'Cylinder oiled and spinning cleanly! Time to fight back!';
  state.banterTimer = 4.0;
  refreshDerivedFlags(state);
  events.push({ type: 'revolver_fixed', x: state.player.x, z: state.player.z });
  return events;
}

function refreshDerivedFlags(state: Act1State): void {
  state.canFixRevolver =
    state.zone === 'street' &&
    state.stage !== 'DOWNED' &&
    state.player.weapon === 'JAMMED_REVOLVER' &&
    state.player.hasMachineOil;

  if (state.zone === 'bedroom') {
    const dDoor = dist2D(
      state.player.x,
      state.player.z,
      ACT1_CONSTANTS.DOOR_TRIGGER_X,
      ACT1_CONSTANTS.DOOR_TRIGGER_Z
    );
    state.interactPrompt = dDoor <= 1.65 ? 'Open Front Door [E]' : null;
    return;
  }

  if (state.stage === 'DOWNED' || state.stage === 'ACT1_CLEARED') {
    state.interactPrompt = null;
    return;
  }

  if (!state.revolverPickup.collected) {
    const dRev = dist2D(
      state.player.x,
      state.player.z,
      state.revolverPickup.x,
      state.revolverPickup.z
    );
    if (dRev <= ACT1_CONSTANTS.PICKUP_RANGE + 0.35) {
      state.interactPrompt = 'Pick Up Rusted Revolver [E]';
      return;
    }
  }

  if (state.kid.hasOil) {
    const dKid = dist2D(state.player.x, state.player.z, state.kid.x, state.kid.z);
    if (dKid <= ACT1_CONSTANTS.KID_INTERACT_RANGE + 0.35) {
      state.interactPrompt =
        state.player.weapon === 'JAMMED_REVOLVER'
          ? 'Grab Machine Oil from Kid [E]'
          : 'Talk to Kid [E]';
      return;
    }
  }

  state.interactPrompt = null;
}

export function stepAct1(state: Act1State, input: Act1Input, rawDt: number): Act1Event[] {
  const dt = Math.min(Math.max(rawDt, 0), 0.1);
  const events: Act1Event[] = [];
  state.elapsedTime += dt;

  if (state.banterTimer > 0) {
    state.banterTimer = Math.max(0, state.banterTimer - dt);
    if (state.banterTimer === 0) {
      state.banterText = '';
    }
  }

  if (state.shotTracerTimer > 0) {
    state.shotTracerTimer = Math.max(0, state.shotTracerTimer - dt);
  }

  if (state.player.invulnTimer > 0) {
    state.player.invulnTimer = Math.max(0, state.player.invulnTimer - dt);
  }
  if (state.player.attackCooldown > 0) {
    state.player.attackCooldown = Math.max(0, state.player.attackCooldown - dt);
  }
  if (state.player.attackAnimTimer > 0) {
    state.player.attackAnimTimer = Math.max(0, state.player.attackAnimTimer - dt);
  }

  if (state.stage === 'DOWNED') {
    refreshDerivedFlags(state);
    return events;
  }

  // Normalize player movement input
  let ix = input.moveX;
  let iz = input.moveZ;
  const inLen = Math.hypot(ix, iz);
  if (inLen > 1) {
    ix /= inLen;
    iz /= inLen;
  }

  const moveX = ix * ACT1_CONSTANTS.PLAYER_SPEED + state.player.knockbackVx;
  const moveZ = iz * ACT1_CONSTANTS.PLAYER_SPEED + state.player.knockbackVz;
  state.player.x += moveX * dt;
  state.player.z += moveZ * dt;

  // Decay player knockback
  const kbDecay = Math.max(0, 1 - 10 * dt);
  state.player.knockbackVx *= kbDecay;
  state.player.knockbackVz *= kbDecay;

  if (inLen > 0.08) {
    const targetYaw = Math.atan2(-ix, -iz);
    state.player.yaw = lerpAngle(state.player.yaw, targetYaw, Math.min(1, 11 * dt));
  }

  if (state.zone === 'bedroom') {
    state.player.x = clamp(state.player.x, -2.05, 2.05);
    state.player.z = clamp(state.player.z, -2.05, 2.05);

    // Keep out of bed & desk footprint gently
    if (state.player.x < -0.95 && state.player.z > 0.2) {
      state.player.x = -0.95;
    }
    if (state.player.x > 0.95 && state.player.z > -0.1 && state.player.z < 0.95) {
      state.player.x = 0.95;
    }

    const dDoor = dist2D(
      state.player.x,
      state.player.z,
      ACT1_CONSTANTS.DOOR_TRIGGER_X,
      ACT1_CONSTANTS.DOOR_TRIGGER_Z
    );
    if (dDoor <= ACT1_CONSTANTS.DOOR_TRIGGER_RADIUS) {
      return enterStreet(state);
    }

    refreshDerivedFlags(state);
    return events;
  }

  // Street bounds
  state.player.x = clamp(state.player.x, -4.5, 4.5);
  state.player.z = clamp(state.player.z, -19.2, -0.6);

  // Kid NPC hopping & greeting
  if (state.kid.isHopping) {
    const dx = state.kid.hopTargetX - state.kid.x;
    const dz = state.kid.hopTargetZ - state.kid.z;
    const d = Math.hypot(dx, dz);
    if (d <= 0.25) {
      state.kid.isHopping = false;
    } else {
      const step = Math.min(d, ACT1_CONSTANTS.KID_HOP_SPEED * dt);
      state.kid.x += (dx / d) * step;
      state.kid.z += (dz / d) * step;
      state.kid.yaw = lerpAngle(state.kid.yaw, Math.atan2(-dx / d, -dz / d), Math.min(1, 9 * dt));
    }
  } else {
    // Face player playfully
    const dx = state.player.x - state.kid.x;
    const dz = state.player.z - state.kid.z;
    if (Math.hypot(dx, dz) > 0.1) {
      state.kid.yaw = lerpAngle(state.kid.yaw, Math.atan2(-dx, -dz), Math.min(1, 5 * dt));
    }
  }

  if (!state.kid.greeted && state.kid.hasOil) {
    const dKid = dist2D(state.player.x, state.player.z, state.kid.x, state.kid.z);
    if (dKid <= ACT1_CONSTANTS.KID_INTERACT_RANGE + 1.2) {
      state.kid.greeted = true;
      const greet =
        "Kid: Psst! Hey big bro! The zombies don't even see me — wanna trade for my shiny oil?";
      state.banterText = greet;
      state.banterTimer = 4.6;
      events.push({ type: 'kid_banter', x: state.kid.x, z: state.kid.z, text: greet });
    }
  }

  // Zombie FSM (strictly targeting ONLY the player — completely ignoring the Kid NPC)
  for (const z of state.zombies) {
    if (z.hitFlashTimer > 0) {
      z.hitFlashTimer = Math.max(0, z.hitFlashTimer - dt);
    }
    if (z.attackCooldown > 0) {
      z.attackCooldown = Math.max(0, z.attackCooldown - dt);
    }

    if (z.state === 'DEAD') {
      z.stateTimer += dt;
      continue;
    }

    // Apply knockback
    z.x = clamp(z.x + z.knockbackVx * dt, -4.5, 4.5);
    z.z = clamp(z.z + z.knockbackVz * dt, -19.2, -0.8);
    const zKbDecay = Math.max(0, 1 - 10 * dt);
    z.knockbackVx *= zKbDecay;
    z.knockbackVz *= zKbDecay;

    const dx = state.player.x - z.x;
    const dz = state.player.z - z.z;
    const d = Math.hypot(dx, dz);
    const dirX = d > 0.001 ? dx / d : 0;
    const dirZ = d > 0.001 ? dz / d : 1;

    if (z.state === 'IDLE') {
      if (d <= ACT1_CONSTANTS.ZOMBIE_DETECT_RANGE) {
        z.state = 'CHASE';
        z.stateTimer = 0;
      }
    } else if (z.state === 'CHASE') {
      z.yaw = lerpAngle(z.yaw, Math.atan2(-dirX, -dirZ), Math.min(1, 7 * dt));
      if (d <= ACT1_CONSTANTS.ZOMBIE_ATTACK_RANGE && z.attackCooldown <= 0) {
        z.state = 'ATTACK';
        z.stateTimer = 0;
        z.strikeEmitted = false;
      } else {
        z.x = clamp(z.x + dirX * ACT1_CONSTANTS.ZOMBIE_CHASE_SPEED * dt, -4.5, 4.5);
        z.z = clamp(z.z + dirZ * ACT1_CONSTANTS.ZOMBIE_CHASE_SPEED * dt, -19.2, -0.8);
      }
    } else if (z.state === 'ATTACK') {
      z.yaw = lerpAngle(z.yaw, Math.atan2(-dirX, -dirZ), Math.min(1, 8 * dt));
      z.stateTimer += dt;
      if (!z.strikeEmitted && z.stateTimer >= ACT1_CONSTANTS.ZOMBIE_ATTACK_WINDUP) {
        z.strikeEmitted = true;
        if (d <= ACT1_CONSTANTS.ZOMBIE_ATTACK_RANGE + 0.55) {
          const hitEvents = applyPlayerDamage(
            state,
            ACT1_CONSTANTS.ZOMBIE_DAMAGE,
            dirX,
            dirZ
          );
          events.push(...hitEvents);
        }
        z.attackCooldown = ACT1_CONSTANTS.ZOMBIE_ATTACK_COOLDOWN;
      }
      if (z.stateTimer >= ACT1_CONSTANTS.ZOMBIE_ATTACK_WINDUP + 0.25) {
        z.state = 'CHASE';
        z.stateTimer = 0;
      }
    }
  }

  refreshDerivedFlags(state);
  return events;
}
