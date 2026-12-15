import test from 'node:test';
import assert from 'node:assert/strict';
import {
  ACT1_CONSTANTS,
  applyPlayerDamage,
  createInitialAct1State,
  stepAct1,
  triggerFixRevolver,
  triggerInteract,
  triggerPrimaryAction,
} from './act1Engine';

test('walking to the bedroom front door transitions cleanly into the ruined street with FISTS', () => {
  const state = createInitialAct1State('bedroom');
  assert.equal(state.zone, 'bedroom');
  assert.equal(state.stage, 'BEDROOM');

  // Walk straight forward (-Z) toward the door trigger
  let doorOpened = false;
  for (let i = 0; i < 40; i++) {
    const events = stepAct1(state, { moveX: 0, moveZ: -1 }, 0.05);
    if (events.some((e) => e.type === 'door_opened')) {
      doorOpened = true;
      break;
    }
  }

  assert.equal(doorOpened, true);
  assert.equal(state.zone, 'street');
  assert.equal(state.stage, 'STREET_FISTS');
  assert.equal(state.player.weapon, 'FISTS');
  assert.equal(state.zombies.length, 3);
  assert.equal(state.kid.hasOil, true);
  assert.equal(state.revolverPickup.collected, false);
});

test('low health triggers ESCAPE alert once hp drops to or below 35', () => {
  const state = createInitialAct1State('street');
  assert.equal(state.player.escapeAlertActive, false);

  // Deal 3 zombie hits (24 * 3 = 72 -> hp = 28 <= 35)
  for (let i = 0; i < 3; i++) {
    state.player.invulnTimer = 0;
    applyPlayerDamage(state, ACT1_CONSTANTS.ZOMBIE_DAMAGE, 0, 1);
  }

  assert.equal(state.player.hp, 28);
  assert.equal(state.player.escapeAlertActive, true);
  assert.equal(state.stage, 'ESCAPE_ALERT');
});

test('zombies strictly ignore the Kid NPC and target only the player', () => {
  const state = createInitialAct1State('street');
  // Place player far away, and place zombie right next to Kid NPC
  state.player.x = 0;
  state.player.z = -1.2;
  state.zombies[0].x = state.kid.x + 0.3;
  state.zombies[0].z = state.kid.z;

  for (let i = 0; i < 20; i++) {
    stepAct1(state, { moveX: 0, moveZ: 0 }, 0.05);
  }

  assert.equal(state.zombies[0].ignoresKidNpc, true);
  assert.equal(state.kid.protectedFromCombat, true);
  // Zombie moves toward player (z increasing toward -1.2), NOT attacking the kid
  assert.ok(state.zombies[0].z > state.kid.z);
});

test('full Act 1 narrative loop: rusted revolver -> jammed click -> kid oil chase -> fix -> shoot zombies -> clear', () => {
  const state = createInitialAct1State('street');

  // 1. Move to rusted revolver and pick it up
  state.player.x = state.revolverPickup.x;
  state.player.z = state.revolverPickup.z + 0.5;
  const pickEvents = triggerInteract(state);
  assert.ok(pickEvents.some((e) => e.type === 'revolver_picked_up'));
  assert.equal(state.player.weapon, 'JAMMED_REVOLVER');
  assert.equal(state.stage, 'REVOLVER_JAMMED');

  // 2. Pulling trigger while jammed emits jammed click and does not shoot
  const jamEvents = triggerPrimaryAction(state);
  assert.ok(jamEvents.some((e) => e.type === 'revolver_jammed_click'));
  assert.equal(state.stage, 'CHASE_KID_FOR_OIL');
  assert.equal(state.shotsFired, 0);

  // 3. Chase the Kid NPC (2 playful evasion hops, then Machine Oil on 3rd interact)
  for (let hop = 0; hop < ACT1_CONSTANTS.KID_EVASION_HOPS; hop++) {
    state.player.x = state.kid.x;
    state.player.z = state.kid.z + 0.6;
    const ev = triggerInteract(state);
    assert.ok(ev.some((e) => e.type === 'kid_hop'));
    assert.equal(state.player.hasMachineOil, false);
    // Let Kid finish hop
    state.kid.x = state.kid.hopTargetX;
    state.kid.z = state.kid.hopTargetZ;
    state.kid.isHopping = false;
  }

  state.player.x = state.kid.x;
  state.player.z = state.kid.z + 0.5;
  const oilEvents = triggerInteract(state);
  assert.ok(oilEvents.some((e) => e.type === 'oil_obtained'));
  assert.equal(state.player.hasMachineOil, true);
  assert.equal(state.kid.hasOil, false);
  assert.equal(state.stage, 'FIX_REVOLVER');

  // 4. Fix the revolver with Machine Oil
  const fixEvents = triggerFixRevolver(state);
  assert.ok(fixEvents.some((e) => e.type === 'revolver_fixed'));
  assert.equal(state.player.weapon, 'WORKING_REVOLVER');
  assert.equal(state.player.ammo, ACT1_CONSTANTS.PROTOTYPE_MAX_AMMO);
  assert.equal(state.stage, 'SHOOT_ZOMBIES');

  // 5. Shoot all 3 zombies (each has 60 HP, revolver deals 65 damage -> 1 shot each!)
  for (const z of state.zombies) {
    state.player.x = z.x;
    state.player.z = z.z + 3.0;
    state.player.yaw = 0; // facing -Z directly at z
    state.player.attackCooldown = 0;
    const shotEvents = triggerPrimaryAction(state);
    assert.ok(shotEvents.some((e) => e.type === 'revolver_shot'));
    assert.ok(shotEvents.some((e) => e.type === 'zombie_dead'));
  }

  assert.equal(state.zombiesDefeated, 3);
  assert.equal(state.stage, 'ACT1_CLEARED');
});
