import { Act1Event } from './act1Engine';

class Act1AudioEngine {
  private ctx: AudioContext | null = null;
  private muted = false;

  public isMuted(): boolean {
    return this.muted;
  }

  public setMuted(next: boolean): void {
    this.muted = next;
  }

  public toggleMute(): boolean {
    this.muted = !this.muted;
    return this.muted;
  }

  public unlock(): void {
    if (typeof window === 'undefined') return;
    if (!this.ctx) {
      const AudioCtor =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
      if (AudioCtor) {
        try {
          this.ctx = new AudioCtor();
        } catch {
          this.ctx = null;
        }
      }
    }
    if (this.ctx && this.ctx.state === 'suspended') {
      void this.ctx.resume();
    }
  }

  public playEvents(events: Act1Event[]): void {
    if (this.muted || events.length === 0) return;
    this.unlock();
    if (!this.ctx) return;

    for (const ev of events) {
      switch (ev.type) {
        case 'door_opened':
          this.playTone(170, 95, 0.28, 'triangle', 0.16);
          break;
        case 'fist_swing':
          this.playNoise(0.08, 700, 0.12);
          break;
        case 'zombie_hit':
          this.playTone(130, 62, 0.14, 'sawtooth', 0.18);
          break;
        case 'zombie_dead':
          this.playTone(190, 52, 0.34, 'sawtooth', 0.2);
          break;
        case 'player_hit':
          this.playTone(110, 55, 0.2, 'square', 0.2);
          break;
        case 'escape_alert':
          this.playTone(540, 420, 0.16, 'sawtooth', 0.18);
          this.playTone(540, 420, 0.16, 'sawtooth', 0.18, 0.2);
          break;
        case 'revolver_picked_up':
          this.playTone(320, 480, 0.14, 'triangle', 0.15);
          break;
        case 'revolver_jammed_click':
          this.playTone(1100, 680, 0.05, 'square', 0.14);
          break;
        case 'kid_hop':
          this.playTone(440, 720, 0.14, 'sine', 0.14);
          break;
        case 'kid_banter':
          this.playTone(520, 620, 0.09, 'sine', 0.08);
          break;
        case 'oil_obtained':
          this.playTone(440, 660, 0.14, 'triangle', 0.15);
          this.playTone(660, 880, 0.18, 'triangle', 0.15, 0.12);
          break;
        case 'revolver_fixed':
          this.playTone(280, 560, 0.12, 'triangle', 0.14);
          this.playTone(560, 840, 0.18, 'triangle', 0.16, 0.11);
          break;
        case 'revolver_shot':
          this.playNoise(0.16, 1200, 0.28);
          this.playTone(180, 48, 0.18, 'sawtooth', 0.22);
          break;
        case 'act1_cleared':
          this.playTone(392, 392, 0.14, 'triangle', 0.15, 0);
          this.playTone(494, 494, 0.14, 'triangle', 0.15, 0.14);
          this.playTone(587, 784, 0.34, 'triangle', 0.18, 0.28);
          break;
        case 'player_downed':
          this.playTone(220, 85, 0.45, 'sawtooth', 0.18);
          break;
      }
    }
  }

  private playTone(
    startHz: number,
    endHz: number,
    durationS: number,
    type: OscillatorType,
    volume: number,
    delayS = 0
  ): void {
    if (!this.ctx) return;
    const now = this.ctx.currentTime + delayS;
    const osc = this.ctx.createOscillator();
    const gain = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(startHz, now);
    osc.frequency.exponentialRampToValueAtTime(Math.max(20, endHz), now + durationS);
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(volume, now + 0.015);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + durationS);
    osc.connect(gain);
    gain.connect(this.ctx.destination);
    osc.start(now);
    osc.stop(now + durationS + 0.02);
  }

  private playNoise(durationS: number, cutoffHz: number, volume: number): void {
    if (!this.ctx) return;
    const sampleCount = Math.max(1, Math.floor(this.ctx.sampleRate * durationS));
    const buffer = this.ctx.createBuffer(1, sampleCount, this.ctx.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < sampleCount; i++) {
      data[i] = (Math.random() * 2 - 1) * (1 - i / sampleCount);
    }
    const src = this.ctx.createBufferSource();
    src.buffer = buffer;

    const filter = this.ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.value = cutoffHz;

    const gain = this.ctx.createGain();
    const now = this.ctx.currentTime;
    gain.gain.setValueAtTime(volume, now);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + durationS);

    src.connect(filter);
    filter.connect(gain);
    gain.connect(this.ctx.destination);
    src.start(now);
  }
}

export const act1Audio = new Act1AudioEngine();
