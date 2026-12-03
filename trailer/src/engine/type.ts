// Fonts for Canvas2D. Noto Sans SC / Noto Serif SC are variable fonts (one face, any weight);
// Archivo (condensed grotesk) and IBM Plex Mono carry the Latin "terminal" voice.

const FACES: { family: string; file: string; weight: string }[] = [
  { family: 'NotoSans', file: 'NotoSansSC-VF.ttf', weight: '100 900' },
  { family: 'NotoSerif', file: 'NotoSerifSC-VF.ttf', weight: '200 900' },
  { family: 'Archivo62', file: 'Archivo-w620-500.ttf', weight: '500' },
  { family: 'Archivo62', file: 'Archivo-w620-700.ttf', weight: '700' },
  { family: 'Archivo62', file: 'Archivo-w620-900.ttf', weight: '900' },
  { family: 'Archivo75', file: 'Archivo-w750-500.ttf', weight: '500' },
  { family: 'Archivo75', file: 'Archivo-w750-700.ttf', weight: '700' },
  { family: 'Archivo75', file: 'Archivo-w750-900.ttf', weight: '900' },
  { family: 'Plex', file: 'IBMPlexMono-Regular.ttf', weight: '400' },
  { family: 'Plex', file: 'IBMPlexMono-Medium.ttf', weight: '500' },
  { family: 'Plex', file: 'IBMPlexMono-SemiBold.ttf', weight: '600' },
];

export async function loadFonts() {
  await Promise.all(FACES.map(async (f) => {
    const face = new FontFace(f.family, `url(fonts/${f.file})`, { weight: f.weight });
    await face.load();
    document.fonts.add(face);
  }));
}

/** CSS font strings. */
export const font = {
  sans: (px: number, wt = 400) => `${wt} ${px}px NotoSans`,
  serif: (px: number, wt = 600) => `${wt} ${px}px NotoSerif`,
  cond: (px: number, wt = 900) => `${wt} ${px}px Archivo62`,
  wide: (px: number, wt = 700) => `${wt} ${px}px Archivo75`,
  mono: (px: number, wt = 500) => `${wt} ${px}px Plex`,
};
