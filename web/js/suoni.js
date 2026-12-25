// Suoni del saloon, tutti sintetici (niente file audio): spari, rimbalzi, carte, bottiglie, campana.
let ctx = null; let rumore = null; let muto = false;
export function sbloccaAudio() {
  try {
    if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
    if (ctx.state === 'suspended') ctx.resume();
  } catch (e) { /* ok */ }
}
export function zitto(v) { muto = v; }
function nota(freq, da, durata, tipo = 'sine', vol = 0.16, a = 0) {
  const o = ctx.createOscillator(); const g = ctx.createGain(); const t = ctx.currentTime + da;
  o.type = tipo; o.frequency.setValueAtTime(freq, t);
  if (a) o.frequency.exponentialRampToValueAtTime(a, t + durata);
  g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + 0.008); g.gain.exponentialRampToValueAtTime(0.001, t + durata);
  o.connect(g); g.connect(ctx.destination); o.start(t); o.stop(t + durata + 0.05);
}
function soffio(da, durata, vol, tipo, freq, a = 0) {
  if (!rumore) {
    rumore = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
    const d = rumore.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
  }
  const s = ctx.createBufferSource(); s.buffer = rumore; const f = ctx.createBiquadFilter(); const g = ctx.createGain(); const t = ctx.currentTime + da;
  f.type = tipo; f.frequency.setValueAtTime(freq, t); if (a) f.frequency.exponentialRampToValueAtTime(a, t + durata);
  g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.001, t + durata);
  s.connect(f); f.connect(g); g.connect(ctx.destination); s.start(t, Math.random()); s.stop(t + durata);
}
const sparo = (da = 0) => { soffio(da, 0.5, 0.55, 'lowpass', 4200, 240); nota(150, da, 0.28, 'triangle', 0.4, 42); soffio(da + 0.09, 0.9, 0.08, 'bandpass', 700, 200); };
const SUONI = {
  tocca: () => nota(620, 0, 0.09, 'triangle', 0.1),
  dadi: () => { for (let i = 0; i < 11; i++) { const d = i * 0.075 + Math.random() * 0.03; soffio(d, 0.035, 0.34 - i * 0.02, 'bandpass', 1700 + Math.random() * 1600); nota(300 + Math.random() * 260, d, 0.04, 'triangle', 0.13); } },
  freccia: () => { soffio(0, 0.28, 0.2, 'bandpass', 3200, 700); nota(210, 0.24, 0.1, 'triangle', 0.2, 120); },
  indiani: () => { for (let i = 0; i < 8; i++) nota(i % 4 ? 92 : 124, i * 0.17, 0.2, 'sine', i % 4 ? 0.28 : 0.42, 55); for (let i = 0; i < 6; i++) soffio(0.7 + i * 0.12, 0.25, 0.14, 'bandpass', 3000, 700); },
  carta: () => soffio(0, 0.12, 0.2, 'highpass', 2400),
  pesca: () => { soffio(0, 0.1, 0.16, 'highpass', 2600); soffio(0.13, 0.1, 0.16, 'highpass', 2900); },
  turno: () => { nota(392, 0, 0.22, 'triangle'); nota(523, 0.14, 0.22, 'triangle'); nota(659, 0.28, 0.4, 'triangle'); },
  sparo: () => sparo(),
  raffica: () => { for (let i = 0; i < 6; i++) sparo(i * 0.11); },
  mancato: () => { nota(2600, 0, 0.5, 'sine', 0.1, 700); soffio(0, 0.05, 0.2, 'highpass', 3000); },
  danno: () => { nota(190, 0, 0.3, 'sawtooth', 0.12, 80); },
  cura: () => { nota(1318, 0, 0.35, 'sine', 0.09); nota(1760, 0.09, 0.5, 'sine', 0.07); },
  estrai: () => { soffio(0, 0.09, 0.2, 'highpass', 2200); nota(440, 0.25, 0.12, 'triangle', 0.08); },
  buono: () => { nota(659, 0, 0.14, 'triangle'); nota(988, 0.12, 0.3, 'triangle'); },
  male: () => { nota(311, 0, 0.18, 'triangle'); nota(208, 0.15, 0.4, 'triangle'); },
  morte: () => { [392, 370, 349, 262].forEach((f, i) => nota(f, i * 0.24, 0.5, 'triangle', 0.15)); nota(98, 0, 1.4, 'sine', 0.2); },
  esplode: () => { soffio(0, 1.6, 0.8, 'lowpass', 1500, 60); nota(80, 0, 1, 'triangle', 0.5, 28); },
  evento: () => { [0, 0.55].forEach((d) => { nota(440, d, 1.3, 'sine', 0.16); nota(1108, d, 0.9, 'sine', 0.07); nota(1760, d, 0.5, 'sine', 0.04); }); },
  treno: () => { [[466, 0, 0.35], [466, 0.45, 0.9]].forEach(([f, d, l]) => { nota(f, d, l, 'triangle', 0.1); nota(f * 1.26, d, l, 'triangle', 0.08); nota(f * 1.5, d, l, 'triangle', 0.06); }); for (let i = 0; i < 7; i++) soffio(0.3 + i * 0.17 - i * i * 0.004, 0.11, 0.22, 'bandpass', 500); },
  fine: () => { [392, 523, 659, 784, 659, 784, 1046].forEach((f, i) => nota(f, i * 0.16, 0.42, 'triangle', 0.15)); },
};
export function suona(n) { if (muto) return; try { sbloccaAudio(); if (ctx) SUONI[n]?.(); } catch (e) { /* ok */ } }
