// Entry: preview player (default) or export mode (?export=1, driven by scripts/render.ts).
import { Engine } from './engine/engine';
import { PW, PH, SCALE } from './engine/gl';
import { TIMELINE } from './timeline';
import { beatAt } from './engine/beat';

const params = new URLSearchParams(location.search);
const EXPORT = params.has('export');
const ONLY = params.get('only');
const FROM = params.get('t') ? parseFloat(params.get('t')!) : null;

const canvas = document.getElementById('c') as HTMLCanvasElement;
canvas.width = PW;
canvas.height = PH;

const engine = new Engine(canvas, TIMELINE);

declare global {
  interface Window { __ltl: any }
}

async function boot() {
  const onlySet = ONLY ? new Set(ONLY.split(',')) : null;
  await engine.init(onlySet ? (e) => onlySet.has(e.id) : undefined);
  if (EXPORT) setupExport();
  else setupPlayer();
}

function setupExport() {
  document.body.classList.add('export');
  window.__ltl = {
    engine,
    duration: engine.duration,
    errors: engine.errors,
    scale: SCALE,
    width: PW,
    height: PH,
    timeline: TIMELINE.map(({ id, start, end }) => ({ id, start, end })),
    still(t: number, samples = 1, shutter = 0.5) { engine.render(t, 1 / 60, true, samples, shutter); },
    /** Render [from, to) at fps and stream raw RGBA frames (bottom-up rows) over a WebSocket, with acks for backpressure. */
    async stream(o: { from: number; to: number; fps: number; ws: string; samples?: number; shutter?: number; inflight?: number }) {
      const ws = new WebSocket(o.ws);
      ws.binaryType = 'arraybuffer';
      let acked = 0;
      ws.onmessage = (e) => { if (typeof e.data === 'string') acked = Math.max(acked, +e.data || 0); };
      await new Promise<void>((res, rej) => { ws.onopen = () => res(); ws.onerror = (e) => rej(e); });
      const dt = 1 / o.fps;
      const n0 = Math.round(o.from * o.fps), n1 = Math.round(o.to * o.fps);
      const buf = new Uint8Array(PW * PH * 4);
      const inflight = o.inflight ?? 4;
      for (let n = n0; n < n1; n++) {
        engine.render(n * dt, dt, false, o.samples ?? 1, o.shutter ?? 0.5);
        await engine.readPixelsAsync(buf);
        while (n - n0 - acked >= inflight) await new Promise((r) => setTimeout(r, 2));
        ws.send(buf);
      }
      while (ws.bufferedAmount > 0) await new Promise((r) => setTimeout(r, 5));
      ws.close();
    },
  };
  window.__ltl.ready = true;
}

function setupPlayer() {
  const ui = document.getElementById('ui')!;
  const scrub = document.getElementById('scrub') as HTMLInputElement;
  const info = document.getElementById('info')!;
  const marks = document.getElementById('marks')!;
  const errs = document.getElementById('errs')!;
  scrub.max = String(engine.duration);
  scrub.step = '0.001';
  if (engine.errors.length) { errs.textContent = engine.errors.join('\n\n'); errs.style.display = 'block'; }
  for (const e of TIMELINE) {
    const m = document.createElement('div');
    m.className = 'mark';
    m.style.left = `${(e.start / engine.duration) * 100}%`;
    m.style.width = `${((e.end - e.start) / engine.duration) * 100}%`;
    m.title = `${e.id} ${e.start.toFixed(2)}–${e.end.toFixed(2)}`;
    m.textContent = e.id;
    m.onclick = () => seek(e.start);
    marks.appendChild(m);
  }
  let t = FROM ?? 0, playing = false, last = 0;
  let loop: [number, number] | null = null;
  const seek = (x: number) => { t = Math.max(0, Math.min(engine.duration - 0.001, x)); };
  const toggle = () => { playing = !playing; last = performance.now(); };
  canvas.onclick = toggle;
  scrub.oninput = () => seek(parseFloat(scrub.value));
  window.addEventListener('keydown', (ev) => {
    if (ev.key === ' ') { ev.preventDefault(); toggle(); }
    if (ev.key === 'ArrowRight') seek(t + (ev.shiftKey ? 5 : 1));
    if (ev.key === 'ArrowLeft') seek(t - (ev.shiftKey ? 5 : 1));
    if (ev.key === '.') seek(t + 1 / 60);
    if (ev.key === ',') seek(t - 1 / 60);
    if (ev.key === 'l') { const e = TIMELINE.find((x) => t >= x.start && t < x.end); loop = loop ? null : e ? [e.start, e.end] : null; }
    if (ev.key === 'h') ui.classList.toggle('hidden');
    if (ev.key === ']') { const e = TIMELINE.find((x) => x.start > t + 0.01); if (e) seek(e.start); }
    if (ev.key === '[') { const es = TIMELINE.filter((x) => x.start < t - 0.3); const e = es[es.length - 1]; if (e) seek(e.start); }
  });
  const tick = () => {
    const now = performance.now();
    if (playing) {
      t += (now - last) / 1000;
      if (loop && t >= loop[1]) t = loop[0];
      if (t >= engine.duration) { t = engine.duration - 0.001; playing = false; }
    }
    last = now;
    engine.render(t, 1 / 60);
    scrub.value = String(t);
    const e = TIMELINE.find((x) => t >= x.start && t < x.end);
    info.textContent = `${t.toFixed(2)}s  beat ${beatAt(t).toFixed(2)}  [${e?.id ?? '—'}]${loop ? '  LOOP' : ''}`;
    requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
  if (import.meta.hot) {
    import.meta.hot.on('vite:afterUpdate', (payload: any) => {
      for (const u of payload.updates ?? []) {
        const m = /scenes\/([\w-]+)\.ts/.exec(u.path ?? '');
        if (m) for (const e of TIMELINE) if (e.id === m[1]) engine.reload(e.id);
      }
    });
  }
}

boot().catch((e) => {
  console.error(e);
  document.body.insertAdjacentHTML('beforeend', `<pre style="color:#f55;position:fixed;top:0;left:0">${String(e?.stack ?? e)}</pre>`);
  window.__ltl = { error: String(e?.stack ?? e) };
});
