import * as THREE from 'three';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { Act1Event, Act1State, Act1Zone } from './act1Engine';

interface ZombieRig {
  root: THREE.Group;
  bodyGroup: THREE.Group;
  bodyMat: THREE.MeshStandardMaterial;
  eyeMat: THREE.MeshStandardMaterial;
  leftArm: THREE.Mesh;
  rightArm: THREE.Mesh;
}

interface SparkParticle {
  mesh: THREE.Mesh;
  vx: number;
  vy: number;
  vz: number;
  life: number;
  maxLife: number;
}

function createWoodFloorTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d');
  if (ctx) {
    ctx.fillStyle = '#5c3f2b';
    ctx.fillRect(0, 0, 512, 512);
    for (let row = 0; row < 10; row++) {
      const y = row * 51.2;
      ctx.fillStyle = row % 2 === 0 ? '#654630' : '#573b27';
      ctx.fillRect(0, y, 512, 49);
      ctx.fillStyle = 'rgba(28,16,8,0.38)';
      ctx.fillRect(0, y + 49, 512, 2.2);
      // Subtle grain streaks
      ctx.fillStyle = 'rgba(255,212,165,0.06)';
      for (let g = 0; g < 6; g++) {
        ctx.fillRect((row * 73 + g * 88) % 512, y + 8 + g * 6, 90, 2);
      }
    }
  }
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(3, 3);
  return tex;
}

function createStreetAsphaltTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d');
  if (ctx) {
    ctx.fillStyle = '#252930';
    ctx.fillRect(0, 0, 512, 512);
    // Asphalt speckle
    for (let i = 0; i < 2400; i++) {
      const x = (i * 97) % 512;
      const y = (i * 53 + Math.floor(i / 5) * 19) % 512;
      ctx.fillStyle = i % 3 === 0 ? 'rgba(255,255,255,0.05)' : 'rgba(0,0,0,0.14)';
      ctx.fillRect(x, y, 2, 2);
    }
    // Faded center street dashes
    ctx.fillStyle = 'rgba(218, 178, 102, 0.28)';
    ctx.fillRect(248, 32, 16, 110);
    ctx.fillRect(248, 288, 16, 110);
    // Sidewalk edge curbs
    ctx.fillStyle = '#393e47';
    ctx.fillRect(0, 0, 34, 512);
    ctx.fillRect(478, 0, 34, 512);
    // Cracks
    ctx.strokeStyle = 'rgba(10,12,16,0.55)';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.moveTo(110, 80);
    ctx.lineTo(155, 130);
    ctx.lineTo(138, 195);
    ctx.moveTo(390, 300);
    ctx.lineTo(352, 345);
    ctx.lineTo(372, 415);
    ctx.stroke();
  }
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(1, 3);
  return tex;
}

function createContactShadowTexture(): THREE.CanvasTexture {
  const c = document.createElement('canvas');
  c.width = 128;
  c.height = 128;
  const ctx = c.getContext('2d');
  if (ctx) {
    const grad = ctx.createRadialGradient(64, 64, 10, 64, 64, 60);
    grad.addColorStop(0, 'rgba(0,0,0,0.48)');
    grad.addColorStop(0.6, 'rgba(0,0,0,0.18)');
    grad.addColorStop(1, 'rgba(0,0,0,0)');
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, 128, 128);
  }
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  return tex;
}

function createContactShadow(tex: THREE.CanvasTexture, radius = 0.58): THREE.Mesh {
  const mat = new THREE.MeshBasicMaterial({
    map: tex,
    transparent: true,
    depthWrite: false,
  });
  const mesh = new THREE.Mesh(new THREE.PlaneGeometry(radius * 2, radius * 2), mat);
  mesh.rotation.x = -Math.PI / 2;
  mesh.position.y = 0.015;
  return mesh;
}

export class Act1SceneController {
  private container: HTMLElement;
  private renderer: THREE.WebGLRenderer;
  private scene: THREE.Scene;
  private camera: THREE.PerspectiveCamera;
  private isSoftwareGl: boolean;
  private disposed = false;

  private sunLight: THREE.DirectionalLight;
  private hemiLight: THREE.HemisphereLight;
  private pmremGenerator: THREE.PMREMGenerator;
  private envRenderTarget: THREE.WebGLRenderTarget;

  private bedroomGroup: THREE.Group;
  private streetGroup: THREE.Group;
  private activeZone: Act1Zone | null = null;

  private shadowTex: THREE.CanvasTexture;
  private woodTex: THREE.CanvasTexture;
  private asphaltTex: THREE.CanvasTexture;

  // Player rig
  private playerRoot: THREE.Group;
  private playerBody: THREE.Group;
  private playerLeftLeg: THREE.Mesh;
  private playerRightLeg: THREE.Mesh;
  private playerRightArm: THREE.Group;
  private playerRevolverVisual: THREE.Group;
  private playerRevolverBarrelMat: THREE.MeshStandardMaterial;

  // Kid rig
  private kidRoot: THREE.Group;
  private kidVisual: THREE.Group;
  private kidOilBottle: THREE.Group;

  // Revolver ground pickup rig
  private pickupRoot: THREE.Group;
  private pickupVisual: THREE.Group;

  // Zombie rigs
  private zombieRigs = new Map<string, ZombieRig>();

  // Tracer & particle pool
  private tracerLine: THREE.Line;
  private tracerPositions: Float32Array;
  private particles: SparkParticle[] = [];
  private particleIdx = 0;

  // Camera & shake
  private camTargetPos = new THREE.Vector3();
  private camLookPos = new THREE.Vector3();
  private trauma = 0;

  // Frame loop handles
  private rafId: number | null = null;
  private timeoutId: number | null = null;
  private resizeObserver: ResizeObserver;

  constructor(container: HTMLElement) {
    this.container = container;

    // Detect software WebGL (SwiftShader / llvmpipe) to adapt quality and pacing
    const probeCanvas = document.createElement('canvas');
    const probeGl = probeCanvas.getContext('webgl2') || probeCanvas.getContext('webgl');
    let rendererStr = '';
    if (probeGl) {
      const dbg = probeGl.getExtension('WEBGL_debug_renderer_info');
      rendererStr = String(
        probeGl.getParameter(dbg ? dbg.UNMASKED_RENDERER_WEBGL : probeGl.RENDERER) || ''
      );
    }
    this.isSoftwareGl = /SwiftShader|llvmpipe|Software/i.test(rendererStr);

    this.renderer = new THREE.WebGLRenderer({
      antialias: !this.isSoftwareGl,
      powerPreference: 'high-performance',
    });
    this.renderer.setPixelRatio(this.isSoftwareGl ? 1 : Math.min(window.devicePixelRatio || 1, 2));
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.12;
    this.renderer.shadowMap.enabled = !this.isSoftwareGl;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.renderer.domElement.style.display = 'block';
    this.renderer.domElement.style.width = '100%';
    this.renderer.domElement.style.height = '100%';
    this.container.appendChild(this.renderer.domElement);

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color('#231d21');

    const w = Math.max(container.clientWidth, 320);
    const h = Math.max(container.clientHeight, 240);
    this.camera = new THREE.PerspectiveCamera(50, w / h, 0.1, 80);
    this.camera.position.set(0, 3.4, 5.2);
    this.renderer.setSize(w, h, false);

    // Subtle procedural IBL via RoomEnvironment
    this.pmremGenerator = new THREE.PMREMGenerator(this.renderer);
    this.envRenderTarget = this.pmremGenerator.fromScene(new RoomEnvironment(), 0.04);
    this.scene.environment = this.envRenderTarget.texture;
    this.scene.environmentIntensity = 0.45;

    // Core Lighting
    this.hemiLight = new THREE.HemisphereLight('#f6cba1', '#2c3342', 0.85);
    this.scene.add(this.hemiLight);

    this.sunLight = new THREE.DirectionalLight('#ffd1a3', 1.7);
    this.sunLight.position.set(6, 11, 5);
    if (!this.isSoftwareGl) {
      this.sunLight.castShadow = true;
      this.sunLight.shadow.mapSize.set(1024, 1024);
      this.sunLight.shadow.camera.near = 1;
      this.sunLight.shadow.camera.far = 36;
      const d = 14;
      this.sunLight.shadow.camera.left = -d;
      this.sunLight.shadow.camera.right = d;
      this.sunLight.shadow.camera.top = d;
      this.sunLight.shadow.camera.bottom = -d;
    }
    this.scene.add(this.sunLight);

    this.shadowTex = createContactShadowTexture();
    this.woodTex = createWoodFloorTexture();
    this.asphaltTex = createStreetAsphaltTexture();

    this.bedroomGroup = this.buildBedroomGroup();
    this.streetGroup = this.buildStreetGroup();
    this.scene.add(this.bedroomGroup);
    this.scene.add(this.streetGroup);

    const playerRig = this.buildPlayerRig();
    this.playerRoot = playerRig.root;
    this.playerBody = playerRig.body;
    this.playerLeftLeg = playerRig.leftLeg;
    this.playerRightLeg = playerRig.rightLeg;
    this.playerRightArm = playerRig.rightArm;
    this.playerRevolverVisual = playerRig.revolverVisual;
    this.playerRevolverBarrelMat = playerRig.revolverBarrelMat;
    this.scene.add(this.playerRoot);

    const kidRig = this.buildKidRig();
    this.kidRoot = kidRig.root;
    this.kidVisual = kidRig.visual;
    this.kidOilBottle = kidRig.oilBottle;
    this.streetGroup.add(this.kidRoot);

    const pickupRig = this.buildRevolverPickupRig();
    this.pickupRoot = pickupRig.root;
    this.pickupVisual = pickupRig.visual;
    this.streetGroup.add(this.pickupRoot);

    // Bullet tracer line
    this.tracerPositions = new Float32Array(6);
    const tracerGeo = new THREE.BufferGeometry();
    tracerGeo.setAttribute('position', new THREE.BufferAttribute(this.tracerPositions, 3));
    const tracerMat = new THREE.LineBasicMaterial({
      color: '#fde68a',
      transparent: true,
      opacity: 0.9,
    });
    this.tracerLine = new THREE.Line(tracerGeo, tracerMat);
    this.tracerLine.visible = false;
    this.scene.add(this.tracerLine);

    // Pooled spark particles
    const sparkGeo = new THREE.BoxGeometry(0.08, 0.08, 0.08);
    for (let i = 0; i < 24; i++) {
      const mat = new THREE.MeshBasicMaterial({ color: '#fbbf24' });
      const mesh = new THREE.Mesh(sparkGeo, mat);
      mesh.visible = false;
      this.scene.add(mesh);
      this.particles.push({ mesh, vx: 0, vy: 0, vz: 0, life: 0, maxLife: 0.35 });
    }

    this.resizeObserver = new ResizeObserver(() => this.handleResize());
    this.resizeObserver.observe(this.container);
  }

  private handleResize(): void {
    if (this.disposed) return;
    const w = Math.max(this.container.clientWidth, 320);
    const h = Math.max(this.container.clientHeight, 240);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h, false);
  }

  public startLoop(onFrame: (dt: number) => void): void {
    let lastMs = performance.now();

    const afterDraw = (fn: () => void) => {
      if (this.disposed) return;
      if (!this.isSoftwareGl) {
        this.rafId = requestAnimationFrame(fn);
        return;
      }
      const gl = this.renderer.getContext() as WebGL2RenderingContext;
      const sync = gl.fenceSync ? gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0) : null;
      if (!sync) {
        this.timeoutId = window.setTimeout(fn, 80);
        return;
      }
      gl.flush();
      const poll = () => {
        if (this.disposed) {
          gl.deleteSync(sync);
          return;
        }
        if (gl.clientWaitSync(sync, 0, 0) === gl.TIMEOUT_EXPIRED) {
          this.timeoutId = window.setTimeout(poll, 12);
        } else {
          gl.deleteSync(sync);
          this.timeoutId = window.setTimeout(fn, 80);
        }
      };
      this.timeoutId = window.setTimeout(poll, 12);
    };

    const tick = () => {
      if (this.disposed) return;
      const now = performance.now();
      const dt = Math.min(0.08, Math.max(0.004, (now - lastMs) / 1000));
      lastMs = now;
      onFrame(dt);
      this.renderer.render(this.scene, this.camera);
      afterDraw(tick);
    };

    tick();
  }

  public handleEvents(events: Act1Event[]): void {
    for (const ev of events) {
      if (ev.type === 'player_hit') {
        this.trauma = Math.min(1, this.trauma + 0.45);
        this.spawnBurst(ev.x ?? 0, 1.0, ev.z ?? 0, '#ef4444', 6);
      } else if (ev.type === 'zombie_hit') {
        this.trauma = Math.min(1, this.trauma + 0.18);
        this.spawnBurst(ev.x ?? 0, 1.1, ev.z ?? 0, '#f97316', 6);
      } else if (ev.type === 'revolver_shot') {
        this.trauma = Math.min(1, this.trauma + 0.36);
        this.spawnBurst(ev.x ?? 0, 1.15, ev.z ?? 0, '#fde047', 7);
      } else if (ev.type === 'revolver_fixed' || ev.type === 'oil_obtained') {
        this.spawnBurst(ev.x ?? 0, 1.1, ev.z ?? 0, '#facc15', 8);
      }
    }
  }

  private spawnBurst(x: number, y: number, z: number, hex: string, count: number): void {
    for (let i = 0; i < count; i++) {
      const p = this.particles[this.particleIdx];
      this.particleIdx = (this.particleIdx + 1) % this.particles.length;
      const mat = p.mesh.material as THREE.MeshBasicMaterial;
      mat.color.set(hex);
      p.mesh.position.set(x, y, z);
      const angle = (i / count) * Math.PI * 2 + Math.random() * 0.6;
      const spd = 1.6 + Math.random() * 2.4;
      p.vx = Math.cos(angle) * spd;
      p.vy = 1.5 + Math.random() * 2.2;
      p.vz = Math.sin(angle) * spd;
      p.maxLife = 0.28 + Math.random() * 0.16;
      p.life = p.maxLife;
      p.mesh.visible = true;
    }
  }

  public syncState(state: Act1State, dt: number): void {
    // 1. Zone atmosphere switching
    if (this.activeZone !== state.zone) {
      this.activeZone = state.zone;
      this.bedroomGroup.visible = state.zone === 'bedroom';
      this.streetGroup.visible = state.zone === 'street';
      if (state.zone === 'bedroom') {
        this.scene.background = new THREE.Color('#2d201c');
        this.scene.fog = new THREE.FogExp2('#2d201c', 0.025);
        this.sunLight.color.set('#ffcf96');
        this.sunLight.intensity = 1.75;
        this.hemiLight.color.set('#ffdcb5');
        this.hemiLight.groundColor.set('#3f2d21');
        this.hemiLight.intensity = 0.95;
      } else {
        this.scene.background = new THREE.Color('#2a303a');
        this.scene.fog = new THREE.FogExp2('#2a303a', 0.048);
        this.sunLight.color.set('#b8c7dc');
        this.sunLight.intensity = 1.25;
        this.hemiLight.color.set('#8fa0b8');
        this.hemiLight.groundColor.set('#22262e');
        this.hemiLight.intensity = 0.85;
        this.syncRubbleMeshes(state);
      }
      // Snap camera on zone switch
      this.camera.position.set(state.player.x, 3.6, state.player.z + 4.8);
    }

    // 2. Player transform & locomotion animation
    this.playerRoot.position.set(state.player.x, 0, state.player.z);
    this.playerRoot.rotation.y = state.player.yaw;

    const swingPhase = state.elapsedTime * 9;
    const isInvulnFlash = state.player.invulnTimer > 0 && Math.floor(state.elapsedTime * 22) % 2 === 0;
    this.playerBody.visible = !isInvulnFlash;

    this.playerLeftLeg.rotation.x = Math.sin(swingPhase) * 0.18;
    this.playerRightLeg.rotation.x = -Math.sin(swingPhase) * 0.18;

    const showRevolver =
      state.player.weapon === 'JAMMED_REVOLVER' || state.player.weapon === 'WORKING_REVOLVER';
    this.playerRevolverVisual.visible = showRevolver;
    this.playerRevolverBarrelMat.color.set(
      state.player.weapon === 'WORKING_REVOLVER' ? '#9ca3af' : '#7c3f23'
    );

    if (state.player.attackAnimTimer > 0) {
      const t = state.player.attackAnimTimer / 0.24;
      if (state.player.lastAttackType === 'FISTS') {
        this.playerRightArm.rotation.x = -1.25 * Math.sin(t * Math.PI);
      } else {
        this.playerRightArm.rotation.x = -1.35 + 0.35 * t;
      }
    } else {
      this.playerRightArm.rotation.x = showRevolver ? -1.15 : -0.15;
    }

    // 3. Street entities
    if (state.zone === 'street') {
      // Kid NPC
      this.kidRoot.position.set(state.kid.x, 0, state.kid.z);
      this.kidRoot.rotation.y = state.kid.yaw;
      const bounce =
        Math.abs(Math.sin(state.elapsedTime * 7.5)) * (state.kid.isHopping ? 0.22 : 0.06);
      this.kidVisual.position.y = bounce;
      this.kidVisual.rotation.z = Math.sin(state.elapsedTime * 4.5) * 0.06;
      this.kidOilBottle.visible = state.kid.hasOil;

      // Revolver pickup
      this.pickupRoot.visible = !state.revolverPickup.collected;
      if (!state.revolverPickup.collected) {
        this.pickupRoot.position.set(state.revolverPickup.x, 0, state.revolverPickup.z);
        this.pickupVisual.rotation.y = state.elapsedTime * 1.6;
        this.pickupVisual.position.y = 0.36 + Math.sin(state.elapsedTime * 3.2) * 0.06;
      }

      // Sync zombies
      const seen = new Set<string>();
      for (const z of state.zombies) {
        seen.add(z.id);
        let rig = this.zombieRigs.get(z.id);
        if (!rig) {
          rig = this.buildZombieRig();
          this.zombieRigs.set(z.id, rig);
          this.streetGroup.add(rig.root);
        }
        rig.root.position.set(z.x, 0, z.z);
        rig.root.rotation.y = z.yaw;

        if (z.state === 'DEAD') {
          rig.bodyGroup.rotation.x = THREE.MathUtils.lerp(
            rig.bodyGroup.rotation.x,
            -Math.PI * 0.48,
            Math.min(1, dt * 8)
          );
          rig.bodyGroup.position.y = THREE.MathUtils.lerp(
            rig.bodyGroup.position.y,
            0.22,
            Math.min(1, dt * 8)
          );
          rig.eyeMat.emissiveIntensity = 0;
          rig.bodyMat.color.set('#373a38');
        } else {
          rig.bodyGroup.rotation.x = 0;
          rig.bodyGroup.position.y = 0;
          rig.bodyGroup.rotation.z =
            z.state === 'CHASE' ? Math.sin(state.elapsedTime * 7 + z.x) * 0.08 : 0;
          rig.bodyMat.color.set(z.hitFlashTimer > 0 ? '#ef4444' : '#4a5c44');
          rig.eyeMat.emissiveIntensity = z.state === 'ATTACK' ? 3.2 : 1.0;
          const armPitch = z.state === 'ATTACK' ? 0.35 : 0.08 * Math.sin(state.elapsedTime * 6 + z.x);
          rig.leftArm.rotation.x = armPitch;
          rig.rightArm.rotation.x = -armPitch;
        }
      }
      for (const [id, rig] of this.zombieRigs.entries()) {
        if (!seen.has(id)) {
          this.streetGroup.remove(rig.root);
          this.zombieRigs.delete(id);
        }
      }
    }

    // 4. Bullet tracer
    if (state.shotTracerTimer > 0 && state.lastShotOrigin && state.lastShotEnd) {
      this.tracerPositions[0] = state.lastShotOrigin.x;
      this.tracerPositions[1] = 1.12;
      this.tracerPositions[2] = state.lastShotOrigin.z;
      this.tracerPositions[3] = state.lastShotEnd.x;
      this.tracerPositions[4] = 1.08;
      this.tracerPositions[5] = state.lastShotEnd.z;
      (this.tracerLine.geometry.attributes.position as THREE.BufferAttribute).needsUpdate = true;
      this.tracerLine.visible = true;
    } else {
      this.tracerLine.visible = false;
    }

    // 5. Particles
    for (const p of this.particles) {
      if (p.life <= 0) continue;
      p.life -= dt;
      if (p.life <= 0) {
        p.mesh.visible = false;
        continue;
      }
      p.vy -= 9.5 * dt;
      p.mesh.position.x += p.vx * dt;
      p.mesh.position.y = Math.max(0.05, p.mesh.position.y + p.vy * dt);
      p.mesh.position.z += p.vz * dt;
      const s = p.life / p.maxLife;
      p.mesh.scale.setScalar(s);
    }

    // 6. Smooth chase camera + trauma shake
    this.trauma = Math.max(0, this.trauma - dt * 1.9);
    const shake = this.trauma * this.trauma * 0.22;
    const shakeX = (Math.random() * 2 - 1) * shake;
    const shakeY = (Math.random() * 2 - 1) * shake;

    if (state.zone === 'bedroom') {
      this.camTargetPos.set(state.player.x * 0.55 + shakeX, 3.1 + shakeY, state.player.z + 3.4);
      this.camLookPos.set(state.player.x * 0.4, 0.95, state.player.z - 1.4);
    } else {
      this.camTargetPos.set(state.player.x * 0.72 + shakeX, 4.35 + shakeY, state.player.z + 5.6);
      this.camLookPos.set(state.player.x * 0.65, 0.95, state.player.z - 2.6);
    }

    this.camera.position.lerp(this.camTargetPos, Math.min(1, dt * 6.5));
    this.camera.lookAt(this.camLookPos);
  }

  private buildBedroomGroup(): THREE.Group {
    const group = new THREE.Group();

    const floorMat = new THREE.MeshStandardMaterial({
      map: this.woodTex,
      roughness: 0.78,
    });
    const wallMat = new THREE.MeshStandardMaterial({ color: '#c4b8a6', roughness: 0.9 });
    const darkWoodMat = new THREE.MeshStandardMaterial({ color: '#492e1c', roughness: 0.72 });
    const deskWoodMat = new THREE.MeshStandardMaterial({ color: '#754e2f', roughness: 0.68 });
    const toyWoodMat = new THREE.MeshStandardMaterial({ color: '#bc9159', roughness: 0.62 });
    const mattressMat = new THREE.MeshStandardMaterial({ color: '#ded9ce', roughness: 0.92 });
    const blanketMat = new THREE.MeshStandardMaterial({ color: '#2b4761', roughness: 0.88 });
    const doorMat = new THREE.MeshStandardMaterial({ color: '#583721', roughness: 0.64 });
    const brassMat = new THREE.MeshStandardMaterial({
      color: '#d9b043',
      roughness: 0.28,
      metalness: 0.75,
    });

    // Warm bedside lamp
    const lamp = new THREE.PointLight('#ffb96b', 2.4, 9);
    lamp.position.set(-1.35, 2.1, 1.35);
    group.add(lamp);

    // 5x5 Floor
    const floor = new THREE.Mesh(new THREE.BoxGeometry(5, 0.2, 5), floorMat);
    floor.position.set(0, -0.1, 0);
    floor.receiveShadow = true;
    group.add(floor);

    // Walls (far wall framing front door + side walls)
    const addBox = (
      parent: THREE.Object3D,
      w: number,
      h: number,
      d: number,
      x: number,
      y: number,
      z: number,
      mat: THREE.Material
    ) => {
      const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat);
      m.position.set(x, y, z);
      m.castShadow = !this.isSoftwareGl;
      m.receiveShadow = true;
      parent.add(m);
      return m;
    };

    addBox(group, 1.9, 3.8, 0.16, -1.55, 1.9, -2.5, wallMat);
    addBox(group, 1.9, 3.8, 0.16, 1.55, 1.9, -2.5, wallMat);
    addBox(group, 1.2, 1.62, 0.16, 0, 2.99, -2.5, wallMat);
    addBox(group, 0.16, 3.8, 5.0, -2.5, 1.9, 0, wallMat);
    addBox(group, 0.16, 3.8, 5.0, 2.5, 1.9, 0, wallMat);

    // Warm dawn window strip on left wall
    const windowGlow = new THREE.Mesh(
      new THREE.PlaneGeometry(1.5, 1.1),
      new THREE.MeshBasicMaterial({ color: '#f5b77b' })
    );
    windowGlow.position.set(-2.4, 1.65, -0.2);
    windowGlow.rotation.y = Math.PI / 2;
    group.add(windowGlow);

    // Bed (back-left)
    const bed = new THREE.Group();
    bed.position.set(-1.62, 0, 1.25);
    group.add(bed);
    addBox(bed, 1.25, 0.32, 2.05, 0, 0.16, 0, darkWoodMat);
    addBox(bed, 1.16, 0.2, 1.94, 0, 0.42, 0, mattressMat);
    addBox(bed, 1.18, 0.08, 1.32, 0, 0.51, -0.28, blanketMat);
    addBox(bed, 0.74, 0.14, 0.42, 0, 0.56, 0.66, mattressMat);
    addBox(bed, 1.25, 0.92, 0.1, 0, 0.46, 1.0, darkWoodMat);

    // Wooden Desk + Wooden Toy Sword (right side)
    const desk = new THREE.Group();
    desk.position.set(1.62, 0, 0.42);
    group.add(desk);
    addBox(desk, 1.2, 0.08, 0.72, 0, 0.76, 0, deskWoodMat);
    addBox(desk, 0.07, 0.72, 0.07, -0.52, 0.36, -0.28, darkWoodMat);
    addBox(desk, 0.07, 0.72, 0.07, 0.52, 0.36, -0.28, darkWoodMat);
    addBox(desk, 0.07, 0.72, 0.07, -0.52, 0.36, 0.28, darkWoodMat);
    addBox(desk, 0.07, 0.72, 0.07, 0.52, 0.36, 0.28, darkWoodMat);

    const toySword = new THREE.Group();
    toySword.position.set(-0.08, 0.825, -0.04);
    toySword.rotation.set(0, 0.38, Math.PI / 2);
    desk.add(toySword);
    const blade = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.025, 0.56, 10), toyWoodMat);
    toySword.add(blade);
    const guard = new THREE.Mesh(new THREE.CylinderGeometry(0.018, 0.018, 0.18, 10), darkWoodMat);
    guard.position.set(0, -0.18, 0);
    guard.rotation.x = Math.PI / 2;
    toySword.add(guard);

    // Front Door + Brass Handle + Subtle Amber Threshold Guide
    const door = new THREE.Group();
    door.position.set(0, 0, -2.44);
    group.add(door);
    addBox(door, 1.12, 2.16, 0.08, 0, 1.08, 0, doorMat);
    addBox(door, 0.14, 0.04, 0.08, 0.38, 1.02, 0.07, brassMat);

    const thresholdRing = new THREE.Mesh(
      new THREE.RingGeometry(0.42, 0.58, 24),
      new THREE.MeshBasicMaterial({ color: '#f59e0b', side: THREE.DoubleSide, transparent: true, opacity: 0.72 })
    );
    thresholdRing.rotation.x = -Math.PI / 2;
    thresholdRing.position.set(0, 0.02, -1.85);
    group.add(thresholdRing);

    return group;
  }

  private buildStreetGroup(): THREE.Group {
    const group = new THREE.Group();
    group.name = 'StreetGroup';

    const streetFloor = new THREE.Mesh(
      new THREE.BoxGeometry(10.5, 0.2, 22),
      new THREE.MeshStandardMaterial({ map: this.asphaltTex, roughness: 0.92 })
    );
    streetFloor.position.set(0, -0.1, -10);
    streetFloor.receiveShadow = true;
    group.add(streetFloor);

    // Flanking ruined neighborhood building silhouettes for atmospheric depth
    const bldgMat = new THREE.MeshStandardMaterial({ color: '#323844', roughness: 0.94 });
    const winLitMat = new THREE.MeshBasicMaterial({ color: '#d97706' });
    const bldgs: Array<[number, number, number, number, number]> = [
      [-6.8, -4.5, 3.2, 6.2, 5.0],
      [6.9, -5.5, 3.2, 5.4, 5.4],
      [-7.0, -11.5, 3.4, 7.2, 6.0],
      [6.8, -12.8, 3.2, 6.4, 5.6],
      [-6.6, -18.2, 3.6, 5.8, 5.2],
      [6.7, -18.8, 3.4, 6.8, 5.4],
    ];
    for (const [bx, bz, bw, bh, bd] of bldgs) {
      const m = new THREE.Mesh(new THREE.BoxGeometry(bw, bh, bd), bldgMat);
      m.position.set(bx, bh / 2, bz);
      group.add(m);
      // Warm distant apartment window sliver
      const w = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.55, 0.8), winLitMat);
      w.position.set(bx > 0 ? bx - bw / 2 - 0.02 : bx + bw / 2 + 0.02, bh * 0.58, bz);
      group.add(w);
    }

    // Two amber streetlamp poles illuminating the fog
    const poleMat = new THREE.MeshStandardMaterial({ color: '#475569', metalness: 0.5, roughness: 0.55 });
    const bulbMat = new THREE.MeshBasicMaterial({ color: '#fbbf24' });
    for (const [lx, lz] of [
      [-4.6, -6.0],
      [4.6, -13.0],
    ]) {
      const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.09, 4.4, 8), poleMat);
      pole.position.set(lx, 2.2, lz);
      group.add(pole);

      const bulb = new THREE.Mesh(new THREE.SphereGeometry(0.18, 10, 10), bulbMat);
      bulb.position.set(lx > 0 ? lx - 0.4 : lx + 0.4, 4.3, lz);
      group.add(bulb);

      const pt = new THREE.PointLight('#f59e0b', 2.2, 11);
      pt.position.set(lx > 0 ? lx - 0.5 : lx + 0.5, 4.1, lz);
      group.add(pt);
    }

    const rubbleContainer = new THREE.Group();
    rubbleContainer.name = 'RubbleContainer';
    group.add(rubbleContainer);

    return group;
  }

  private syncRubbleMeshes(state: Act1State): void {
    const container = this.streetGroup.getObjectByName('RubbleContainer');
    if (!container || container.children.length > 0) return;

    const concreteMat = new THREE.MeshStandardMaterial({ color: '#464b54', roughness: 0.92 });
    const brickMat = new THREE.MeshStandardMaterial({ color: '#6b4238', roughness: 0.9 });

    for (const r of state.rubble) {
      const mesh = new THREE.Mesh(
        new THREE.BoxGeometry(r.w, r.h, r.d),
        r.isBrick ? brickMat : concreteMat
      );
      mesh.position.set(r.x, r.h / 2, r.z);
      mesh.rotation.y = r.rotY;
      mesh.castShadow = !this.isSoftwareGl;
      mesh.receiveShadow = true;
      container.add(mesh);
    }
  }

  private buildPlayerRig() {
    const root = new THREE.Group();
    root.add(createContactShadow(this.shadowTex, 0.56));

    const body = new THREE.Group();
    root.add(body);

    const jacketMat = new THREE.MeshStandardMaterial({ color: '#2b5b78', roughness: 0.72 });
    const pantsMat = new THREE.MeshStandardMaterial({ color: '#1f2937', roughness: 0.85 });
    const skinMat = new THREE.MeshStandardMaterial({ color: '#d8a684', roughness: 0.74 });
    const hairMat = new THREE.MeshStandardMaterial({ color: '#1e1b18', roughness: 0.82 });
    const packMat = new THREE.MeshStandardMaterial({ color: '#785a3a', roughness: 0.84 });

    const leftLeg = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.68, 0.2), pantsMat);
    leftLeg.position.set(-0.14, 0.34, 0);
    body.add(leftLeg);

    const rightLeg = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.68, 0.2), pantsMat);
    rightLeg.position.set(0.14, 0.34, 0);
    body.add(rightLeg);

    const torso = new THREE.Mesh(new THREE.BoxGeometry(0.52, 0.66, 0.3), jacketMat);
    torso.position.set(0, 1.0, 0);
    torso.castShadow = !this.isSoftwareGl;
    body.add(torso);

    const backpack = new THREE.Mesh(new THREE.BoxGeometry(0.38, 0.48, 0.16), packMat);
    backpack.position.set(0, 1.04, 0.22);
    body.add(backpack);

    const head = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.34, 0.32), skinMat);
    head.position.set(0, 1.54, 0);
    body.add(head);

    const hair = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.12, 0.34), hairMat);
    hair.position.set(0, 1.72, 0.01);
    body.add(hair);

    const leftArm = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.56, 0.16), jacketMat);
    leftArm.position.set(-0.34, 1.02, 0);
    body.add(leftArm);

    const rightArm = new THREE.Group();
    rightArm.position.set(0.34, 1.24, 0);
    body.add(rightArm);

    const rightArmMesh = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.56, 0.16), jacketMat);
    rightArmMesh.position.set(0, -0.22, 0);
    rightArm.add(rightArmMesh);

    const revolverVisual = new THREE.Group();
    revolverVisual.position.set(0, -0.5, -0.14);
    revolverVisual.rotation.x = Math.PI / 2;
    revolverVisual.visible = false;
    rightArm.add(revolverVisual);

    const revolverBarrelMat = new THREE.MeshStandardMaterial({
      color: '#7c3f23',
      metalness: 0.65,
      roughness: 0.45,
    });
    const barrel = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.07, 0.32), revolverBarrelMat);
    barrel.position.set(0, 0.04, -0.12);
    revolverVisual.add(barrel);

    const drum = new THREE.Mesh(
      new THREE.CylinderGeometry(0.05, 0.05, 0.1, 10),
      revolverBarrelMat
    );
    drum.rotation.x = Math.PI / 2;
    drum.position.set(0, 0.02, 0.04);
    revolverVisual.add(drum);

    return {
      root,
      body,
      leftLeg,
      rightLeg,
      rightArm,
      revolverVisual,
      revolverBarrelMat,
    };
  }

  private buildZombieRig(): ZombieRig {
    const root = new THREE.Group();
    root.add(createContactShadow(this.shadowTex, 0.54));

    const bodyGroup = new THREE.Group();
    root.add(bodyGroup);

    const bodyMat = new THREE.MeshStandardMaterial({ color: '#4a5c44', roughness: 0.88 });
    const coatMat = new THREE.MeshStandardMaterial({ color: '#2e2b33', roughness: 0.92 });
    const eyeMat = new THREE.MeshStandardMaterial({
      color: '#f97316',
      emissive: '#ea580c',
      emissiveIntensity: 1.0,
    });

    const torso = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.72, 0.3), coatMat);
    torso.position.set(0, 1.02, 0);
    torso.rotation.x = 0.2;
    torso.castShadow = !this.isSoftwareGl;
    bodyGroup.add(torso);

    const head = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.34, 0.32), bodyMat);
    head.position.set(0, 1.54, -0.08);
    bodyGroup.add(head);

    const eyes = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.06, 0.04), eyeMat);
    eyes.position.set(0, 1.56, -0.25);
    bodyGroup.add(eyes);

    const leftArm = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.14, 0.62), bodyMat);
    leftArm.position.set(-0.35, 1.24, -0.32);
    bodyGroup.add(leftArm);

    const rightArm = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.14, 0.62), bodyMat);
    rightArm.position.set(0.35, 1.24, -0.32);
    bodyGroup.add(rightArm);

    for (const side of [-1, 1]) {
      const leg = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.68, 0.2), coatMat);
      leg.position.set(side * 0.15, 0.34, 0);
      bodyGroup.add(leg);
    }

    return { root, bodyGroup, bodyMat, eyeMat, leftArm, rightArm };
  }

  private buildKidRig() {
    const root = new THREE.Group();
    root.add(createContactShadow(this.shadowTex, 0.44));

    const visual = new THREE.Group();
    root.add(visual);

    const hoodieMat = new THREE.MeshStandardMaterial({ color: '#e59226', roughness: 0.78 });
    const skinMat = new THREE.MeshStandardMaterial({ color: '#a8b888', roughness: 0.75 });
    const capMat = new THREE.MeshStandardMaterial({ color: '#2563eb', roughness: 0.72 });
    const oilMat = new THREE.MeshStandardMaterial({
      color: '#facc15',
      emissive: '#ca8a04',
      emissiveIntensity: 0.65,
      metalness: 0.55,
      roughness: 0.24,
    });

    const legs = new THREE.Mesh(
      new THREE.BoxGeometry(0.32, 0.42, 0.22),
      new THREE.MeshStandardMaterial({ color: '#334155', roughness: 0.85 })
    );
    legs.position.set(0, 0.21, 0);
    visual.add(legs);

    const torso = new THREE.Mesh(new THREE.BoxGeometry(0.38, 0.48, 0.26), hoodieMat);
    torso.position.set(0, 0.66, 0);
    visual.add(torso);

    const head = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.28, 0.28), skinMat);
    head.position.set(0, 1.06, 0);
    visual.add(head);

    const cap = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.1, 0.36), capMat);
    cap.position.set(0, 1.22, -0.02);
    visual.add(cap);

    // Held Machine Oil bottle
    const oilBottle = new THREE.Group();
    oilBottle.position.set(0.3, 0.84, -0.18);
    visual.add(oilBottle);

    const bottleBody = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.08, 0.26, 10), oilMat);
    oilBottle.add(bottleBody);

    const spout = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.035, 0.14, 10), oilMat);
    spout.position.set(0, 0.18, 0);
    oilBottle.add(spout);

    return { root, visual, oilBottle };
  }

  private buildRevolverPickupRig() {
    const root = new THREE.Group();
    const visual = new THREE.Group();
    visual.position.set(0, 0.36, 0);
    root.add(visual);

    const rustMat = new THREE.MeshStandardMaterial({
      color: '#8c4a27',
      emissive: '#9a3412',
      emissiveIntensity: 0.55,
      metalness: 0.55,
      roughness: 0.62,
    });
    const gripMat = new THREE.MeshStandardMaterial({ color: '#452615', roughness: 0.88 });

    const barrel = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.09, 0.42), rustMat);
    barrel.position.set(0, 0.06, -0.14);
    visual.add(barrel);

    const drum = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.07, 0.14, 12), rustMat);
    drum.rotation.x = Math.PI / 2;
    drum.position.set(0, 0.04, 0.06);
    visual.add(drum);

    const grip = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.22, 0.1), gripMat);
    grip.rotation.x = -0.32;
    grip.position.set(0, -0.08, 0.16);
    visual.add(grip);

    const markerRing = new THREE.Mesh(
      new THREE.RingGeometry(0.36, 0.52, 24),
      new THREE.MeshBasicMaterial({
        color: '#f59e0b',
        side: THREE.DoubleSide,
        transparent: true,
        opacity: 0.78,
      })
    );
    markerRing.rotation.x = -Math.PI / 2;
    markerRing.position.y = 0.025;
    root.add(markerRing);

    return { root, visual };
  }

  public dispose(): void {
    if (this.disposed) return;
    this.disposed = true;
    if (this.rafId !== null) cancelAnimationFrame(this.rafId);
    if (this.timeoutId !== null) clearTimeout(this.timeoutId);
    this.resizeObserver.disconnect();
    this.scene.traverse((obj) => {
      if ((obj as THREE.Mesh).isMesh) {
        const mesh = obj as THREE.Mesh;
        mesh.geometry?.dispose();
        const mat = mesh.material;
        if (Array.isArray(mat)) {
          mat.forEach((m) => m.dispose());
        } else if (mat) {
          mat.dispose();
        }
      }
    });
    this.shadowTex.dispose();
    this.woodTex.dispose();
    this.asphaltTex.dispose();
    this.envRenderTarget.dispose();
    this.pmremGenerator.dispose();
    this.renderer.dispose();
    if (this.renderer.domElement.parentNode === this.container) {
      this.container.removeChild(this.renderer.domElement);
    }
  }
}
