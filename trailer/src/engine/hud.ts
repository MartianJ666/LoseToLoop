// Global overlay in the flat "terminal" style: thin corner brackets, a chapter tag top-left,
// a running timecode and record counter top-right, and a fine tick ruler along the bottom.
// Scenes switch it with post.hud (opacity), post.paper (ink on light frames), hudTag / hudNote.
import { Layer2D, W, H } from './gl';
import { rgba } from './palette';
import { font } from './type';
import { clamp, frameIdx } from './util';
import type { PostParams } from './post';

export class Hud {
  layer = new Layer2D();

  draw(t: number, dur: number, p: PostParams) {
    const L = this.layer, c = L.ctx;
    L.clear();
    const a = clamp(p.hud);
    if (a <= 0.001) return L.upload();
    const ink = p.paper > 0.5 ? 'ink' : 'bone';
    c.globalAlpha = a;
    c.strokeStyle = rgba(ink, 0.55);
    c.lineWidth = 1.5;
    // corner brackets
    const m = 44, k = 26;
    c.beginPath();
    c.moveTo(m, m + k); c.lineTo(m, m); c.lineTo(m + k, m);
    c.moveTo(W - m - k, m); c.lineTo(W - m, m); c.lineTo(W - m, m + k);
    c.moveTo(m, H - m - k); c.lineTo(m, H - m); c.lineTo(m + k, H - m);
    c.moveTo(W - m - k, H - m); c.lineTo(W - m, H - m); c.lineTo(W - m, H - m - k);
    c.stroke();

    // timecode top-right (frames at 60 fps)
    const fi = frameIdx(t);
    const s = Math.floor(fi / 60), ff = fi % 60;
    const tc = `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}:${String(ff).padStart(2, '0')}`;
    c.font = font.mono(15, 500);
    c.textBaseline = 'alphabetic';
    c.textAlign = 'right';
    c.letterSpacing = '2px';
    c.fillStyle = rgba(ink, 0.7);
    c.fillText(tc, W - m - 8, m + 26);
    c.fillStyle = rgba(ink, 0.4);
    c.font = font.mono(12, 500);
    c.fillText('LTL // PLAYBACK', W - m - 8, m + 46);
    // REC dot
    if (Math.floor(t * 1.25) % 2 === 0) {
      c.fillStyle = rgba('red', 0.9);
      c.beginPath(); c.arc(W - m - 170, m + 21, 5, 0, Math.PI * 2); c.fill();
    }

    // chapter tag top-left
    c.textAlign = 'left';
    if (p.hudTag) {
      c.fillStyle = rgba(ink, 0.9);
      c.fillRect(m + 8, m + 10, 6, 22);
      c.font = font.wide(18, 700);
      c.letterSpacing = '4px';
      c.fillText(p.hudTag, m + 24, m + 28);
    }
    if (p.hudNote) {
      c.font = font.sans(14, 500);
      c.letterSpacing = '3px';
      c.fillStyle = rgba(ink, 0.55);
      c.fillText(p.hudNote, m + 24, m + 52);
    }

    // bottom progress ruler
    const x0 = m + 60, x1 = W - m - 60, y = H - m - 2;
    c.strokeStyle = rgba(ink, 0.25);
    c.lineWidth = 1;
    c.beginPath();
    for (let i = 0; i <= 120; i++) {
      const x = x0 + ((x1 - x0) * i) / 120;
      const h = i % 10 === 0 ? 10 : 4;
      c.moveTo(x, y); c.lineTo(x, y - h);
    }
    c.stroke();
    const px = x0 + (x1 - x0) * clamp(t / dur);
    c.fillStyle = rgba(ink, 0.8);
    c.fillRect(x0, y - 1, px - x0, 2);
    c.fillRect(px - 1, y - 16, 2, 16);
    c.letterSpacing = '0px';
    c.globalAlpha = 1;
    return L.upload();
  }
}
