// Footsteps for any room that has an AudioContext but not the full Soundscape kit.
//   import { Walker } from '../shared/footsteps.js';
//   const w = new Walker(ctx, destinationNode);          // destination: the node the room's sound goes to
//   w.walk(metresMovedThisFrame, { running: false, surface: 'fir' });   // call every frame you move
// Surfaces are the ones in sfx-synth.js (fir, rug, flagstone, basalt, marble, moss, grass, gravel, wetstone, metal, puddle).
// Everything is synthesised on the fly: no files.
import { footstep, SURFACES } from './sfx-synth.js';

export class Walker {
  constructor(ctx, dest, { level = 0.4 } = {}) {
    this.kit = { ctx, dry: dest, wet: null };
    this.level = level; this.stride = 0; this.foot = 0;
  }
  step(surface = 'fir', { running = false } = {}) {
    if (this.kit.ctx.state === 'suspended') return;
    this.foot ^= 1;
    footstep(this.kit, this.kit.ctx.currentTime + 0.005, {
      surface: SURFACES[surface] ? surface : 'fir', pan: (this.foot ? 1 : -1) * 0.08, level: this.level, wet: 0, weight: running ? 1.25 : 1,
    });
  }
  walk(metres, { running = false, surface = 'fir' } = {}) {
    if (!(metres > 0)) return;
    this.stride += metres;
    const stride = running ? 1.1 : 0.72;
    for (let guard = 0; this.stride >= stride && guard < 3; guard++) { this.stride -= stride; this.step(surface, { running }); }
    if (this.stride > stride * 3) this.stride = 0;
  }
}
