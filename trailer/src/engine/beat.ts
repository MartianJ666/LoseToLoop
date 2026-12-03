// Fixed tempo grid. The trailer ships without sound, but every cut and accent sits on this
// grid so a score written at this tempo lines up with the picture.
export const BPM = 80;
export const BEAT = 60 / BPM; // 0.75 s
export const BAR = BEAT * 4; // 3 s
export const beatAt = (t: number) => t / BEAT;
export const barAt = (t: number) => t / BAR;
/** Time of beat n (may be fractional). */
export const B = (n: number) => n * BEAT;
/** Time of bar n (may be fractional). */
export const BARS = (n: number) => n * BAR;
