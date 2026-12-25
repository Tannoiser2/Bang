// Il telefono del giocatore (o il computer di chi è lontano): ruolo e mano segreti, decisioni, e in piccolo tutto il tavolo.
// Le carte sono i comandi: si tocca la carta e, se serve, il bersaglio. Le regole girano sul tavolo (TV).
import { creaRete, RADICE, vela, svela } from './rete.js';
import { sbloccaAudio, suona } from './suoni.js';

const q = new URLSearchParams(location.search);
const app = document.getElementById('app');
const velo = document.getElementById('velo');
let rete = null; let D = null; let X = null; const LIBRI = {};
let codice = (q.get('s') || '').toUpperCase().replace(/[^A-Z]/g, '');
let uid = ''; let nome = localStorage.getItem('bang_nome') || ''; let slot = -1; let posti = {};
let S = null; let mio = null; let io = -1;
let sel = null;           // cosa ho toccato nel mio turno: {c} carta oppure {k} mossa
let op = '';              // mossa scelta che aspetta un bersaglio
let scelte = []; let vista = -1; let inviata = -1;
let finestra = null;      // funzione che disegna la finestra aperta
let ultimaScena = -1; let fineVista = false; let capitolo = 0; let pagina = 0;

const esc = (s) => String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const im = (n) => `img/${n}.webp`;
const ic = (c) => 'c' + String(c).padStart(3, '0');
const tipo = (c) => D.mazzo[c][0];
const chiave = () => uid + ':' + codice;
const $ = (s, r = document) => r.querySelector(s);
const tutti = (s, r, f) => r.querySelectorAll(s).forEach(f);
function su(el, f) { if (el) el.addEventListener('click', (e) => { e.stopPropagation(); f(e); }); }
function atto(k, v) { return rete.push(`${RADICE}/${codice}/acts`, { s: slot, k, v: String(v ?? '') }); }
const dadi = () => S?.gioco === 'dadi';      // BANG! The Dice Game
const REG = () => LIBRI[dadi() ? 'dadi' : 'carte'];
const logoImg = () => im(dadi() ? 'logo_dadi' : 'logo');
const imRuolo = (r) => im((dadi() ? 'q_' : 'r_') + r);
function nomeImg(n) {
  const k = n.slice(2); const y = { x_: 'pers', q_: 'ruoli', y_: 'facce' }[n.slice(0, 2)];
  if (y) return X[y][k].n;
  return { p_: () => D.pers[k].n, e_: () => D.eventi[k].n, g_: () => D.equip[k].n, r_: () => D.ruoli[k].n, s_: () => D.staz[k].n, o_: () => D.loco[k].n, i_: () => D.imp[k].n, l_: () => D.pers[k].n + ', la Leggenda', d_: () => '' }[n.slice(0, 2)]?.() ?? D.tipi[tipo(Number(n.slice(1)))].n;
}
function descrImg(n) {
  const k = n.slice(2); const y = { x_: 'pers', q_: 'ruoli', y_: 'facce' }[n.slice(0, 2)];
  if (y) return `${X[y][k].d} ${X[y][k].nota || ''}`;
  const f = { p_: () => D.pers[k].d, e_: () => D.eventi[k].d, g_: () => `${D.equip[k].d} Costa ${D.equip[k].c} pepite.`, r_: () => D.ruoli[k].d, s_: () => D.staz[k].d, o_: () => D.loco[k].d, i_: () => D.imp[k].d, l_: () => D.leg[k], d_: () => '' }[n.slice(0, 2)];
  if (f) return f();
  const t = D.tipi[tipo(Number(n.slice(1)))];
  if (D.mazzo[Number(n.slice(1))][3] === 'vagoni') {
    const i = S?.tr?.vag.indexOf(Number(n.slice(1))) ?? -1; const st = i >= 0 ? stazione(i) : '';
    return t.d + (i < 0 ? ' Vale come carta blu.' : (st ? ` È a ${D.staz[st].n}: ${D.staz[st].d.toLowerCase()}` : ' Non è ancora davanti a una stazione.'));
  }
  return t.d + ({ m: '', a: ' Resta in gioco con 3 cariche.', b: ' Resta in gioco davanti a te.', v: ' Resta in gioco: si usa dal turno dopo.' }[t.b]);
}

const stazione = (i) => S.tr.st[S.tr.pos - 1 - i] || '';
const ritratto = (g) => im(dadi() ? 'fx_' + g.p : 'f_' + (g.lg ? 'l_' : '') + g.p);
const figura = (g) => (dadi() ? 'x_' : (g.lg ? 'l_' : 'p_')) + g.p;
const abil = (g) => (dadi() ? X.pers[g.p].d : g.lg ? D.leg[g.p] : D.pers[g.p].d);

// ------------------------------------------------------------------ ingresso
function schermataCodice(msg = '') {
  velo.innerHTML = '';
  app.innerHTML = `<div class="ingresso"><img class="logo" src="${im('logo')}" alt="BANG!"><div class="perg"><h2>Entra al saloon</h2><p>Scrivi il codice che vedi sulla TV.</p>
    <input id="cod" maxlength="4" autocomplete="off" autocapitalize="characters" value="${esc(codice)}"><p class="avviso">${esc(msg)}</p><button class="rosso grande" id="ok">ENTRA</button></div></div>`;
  su($('#ok'), () => { codice = $('#cod').value.toUpperCase().replace(/[^A-Z]/g, ''); if (codice.length === 4) avvia(); else schermataCodice('Il codice ha 4 lettere.'); });
}
function schermataNome(msg = '') {
  app.innerHTML = `<div class="ingresso"><img class="logo" src="${im('logo')}" alt="BANG!"><div class="perg"><h2>Stanza ${esc(codice)}</h2><p>Come ti chiami, straniero?</p>
    <input id="nome" maxlength="12" autocomplete="off" value="${esc(nome)}"><p class="avviso">${esc(msg)}</p><button class="rosso grande" id="entra">SIEDITI AL TAVOLO</button></div></div>`;
  su($('#entra'), () => { nome = $('#nome').value.trim().slice(0, 12); if (!nome) { schermataNome('Scrivi il tuo nome.'); return; } localStorage.setItem('bang_nome', nome); sbloccaAudio(); siediti(); });
}
async function siediti() {
  const p = `${RADICE}/${codice}/seats`;
  const a = (await rete.get(p)) || {};
  for (let i = 0; i < 8; i++) if (a[i]?.uid === uid) { slot = i; await rete.set(`${p}/${i}`, { uid, name: nome }); disegna(); return; }
  if (S && S.g && S.fase !== 'sala') { schermataNome('La partita è già cominciata: entrerai alla prossima.'); return; }
  for (let i = 0; i < 8; i++) {
    if (a[i]) continue;
    try { await rete.set(`${p}/${i}`, { uid, name: nome }); slot = i; rete.set(`${RADICE}/${codice}/members/${uid}`, true).catch(() => {}); disegna(); return; } catch (e) { /* posto appena preso */ }
  }
  schermataNome('Il tavolo è pieno.');
}
function sala() {
  const capo = S.capo === slot; const esp = Object.keys(NOMI_ESP);
  app.innerHTML = `<div class="ingresso"><img class="logo" style="width:min(40vw,190px)" src="${logoImg()}" alt="BANG!"><div class="perg"><h2>In attesa al saloon</h2>
    <div class="lista">${S.g.map((g) => `<div class="${g.s === slot ? 'io' : ''}">${esc(g.n)}${g.b ? ' (computer)' : ''}</div>`).join('')}</div>
    ${capo ? `<div class="fila due-giochi"><button data-gi="carte" class="${dadi() ? '' : 'chiaro'}">DI CARTE</button><button data-gi="dadi" class="${dadi() ? 'chiaro' : ''}">DI DADI</button></div>${dadi() ? '<p>Sei il capotavola: quando siete tutti dai il via.</p>' : '<p>Sei il capotavola: scegli le espansioni e dai il via.</p>'}<div class="esp" ${dadi() ? 'style="display:none"' : ''}>${esp.map((e) => `<button data-e="${e}" class="${S.esp.includes(e) ? 'rosso' : ''}">${NOMI_ESP[e]}</button>`).join('')}</div>
    <div class="fila"><button data-b="-">MENO</button><span>Computer: ${S.g.filter((g) => g.b).length}</span><button data-b="+">PIÙ</button></div>
    <button class="rosso grande" data-k="via" ${S.ok ? '' : 'disabled'}>${S.ok ? 'SI COMINCIA!' : 'SERVONO 3 GIOCATORI'}</button>` : '<p>Quando siete tutti, si comincia dalla TV o dal telefono del primo arrivato.</p>'}</div>
    <button id="reg">REGOLAMENTO</button></div>`;
  tutti('[data-e]', app, (b) => su(b, () => atto('esp', b.dataset.e)));
  tutti('[data-gi]', app, (b) => su(b, () => atto('gioco', b.dataset.gi)));
  tutti('[data-b]', app, (b) => su(b, () => atto('bot', b.dataset.b)));
  su($('[data-k="via"]'), () => atto('via', ''));
  su($('#reg'), apriRegole);
}
const NOMI_ESP = { dodge: 'Dodge City', noon: 'Mezzogiorno di fuoco', pugno: 'Per un pugno di carte', wws: 'Wild West Show', gold: 'Gold Rush', valle: 'La valle delle ombre', armed: 'Armed & Dangerous', rapina: 'Rapina al treno', leggende: 'Leggende', ombre: 'Pistoleri ombra', promo: 'Carte promo' };

// ------------------------------------------------------------------ partita
const domanda = () => (mio && mio.q && mio.q.id !== inviata ? mio.q : null);
function rispondi(c) {
  const d = domanda(); if (!d) return;
  inviata = d.id; sel = null; op = ''; scelte = []; finestra = null;
  suona('carta');
  atto('r', vela(JSON.stringify({ q: d.id, c }), chiave()));
  disegna();
  // se la risposta si perde per strada, dopo un po' si può ripetere
  setTimeout(() => { if (inviata === d.id && mio?.q?.id === d.id) { inviata = -1; disegna(); } }, 6000);
}
function mosse(d) {
  if (!d || d.tipo !== 'turno' || !sel) return [];
  return d.opz.filter((o) => (sel.c !== undefined ? o.c === sel.c : (sel.im ? o.img === sel.im && o.c === undefined : o.k === sel.k)));
}
function vitaHtml(g) { let s = ''; for (let i = 0; i < g.m; i++) s += `<img src="${im(i < g.v ? 't_vita' : 't_vuota')}" alt="">`; return `<span class="vita">${s}</span>`; }

function bersagliAttivi(d) {
  const m = {};
  if (!d) return m;
  if (d.tipo === 'turno') { const l = mosse(d); for (const o of l) if (o.b && (l.length === 1 || op === o.k)) for (const p of o.b) m[p] = `${o.k}>${p}`; }
  else for (const o of d.opz) if (o.g !== undefined && !o.img) m[o.g] = o.k;
  return m;
}
function giocatore(p, mira) {
  const g = S.g[p]; const r = g.r || (p === io ? mio?.r : '');
  const cg = [...g.j.map(ic), ...g.e.map((e) => 'g_' + e)];
  return `<div class="g ${S.turno === p ? 'turno' : ''} ${g.w ? '' : 'morto'} ${mira[p] ? 'mira' : ''}" data-p="${p}"><img class="f" src="${ritratto(g)}" alt="">
    <div class="d"><div class="n" style="padding-right:${r ? 24 : 0}px">${esc(g.n)}</div>
    <div class="riga" style="padding-right:${r ? 24 : 0}px">${g.f ? (g.f === 2 ? 'OMBRA' : 'FANTASMA') : (g.w ? vitaHtml(g) : 'ELIMINATO')}${mio?.d?.[p] ? `<span class="dist">dist. ${mio.d[p]}</span>` : ''}</div>
    <div class="riga"><span class="m"><img src="${im('d_gioco')}" alt="">${g.h}</span>${S.esp.includes('gold') ? `<span class="m"><img src="${im('t_pepita')}" alt="">${g.o}</span>` : ''}${segni(p, g)}<span class="cg">${cg.map((n) => `<img src="${im(n)}" alt="">`).join('')}</span></div></div>
    ${r ? `<img class="r" src="${im('r_' + r)}" alt="">` : ''}</div>`;
}
// cariche sul personaggio e segnalini Fama
function segni(p, g) {
  return `${g.k ? `<span class="m"><img src="${im('t_carica')}" alt="">${g.k}</span>` : ''}${g.fa !== undefined && !g.lg ? `<span class="m"><img src="${im('t_fama' + (p % 8))}" alt="">${g.fa}</span>` : ''}`;
}
// il treno e le Imprese: una riga di figure da toccare
function campo(d) {
  const att = (n) => d?.tipo === 'turno' && d.opz.some((o) => o.img === n && o.c === undefined);
  let h = '';
  if (S.tr) {
    h += `<div class="lo" data-t="o_${S.tr.loco}" style="background-image:url(${im('o_' + S.tr.loco)})"></div>`;
    h += S.tr.vag.map((c, i) => { const st = stazione(i); const n = ic(c); return `<div class="vg ${att(n) ? 'puo' : ''} ${sel?.im === n ? 'su' : ''}" data-t="${n}"><i style="background-image:url(${im(n)})"></i><span>${st ? esc(D.staz[st].n) : 'in arrivo'}</span></div>`; }).join('');
  }
  if (S.imp) h += S.imp.map((x) => { const n = 'i_' + x.k; return `<div class="ip ${att(n) ? 'puo' : ''} ${sel?.im === n ? 'su' : ''}" data-t="${n}" style="background-image:url(${im(n)})">${x.s.some(([q]) => Number(q) === io) ? `<img src="${im('t_fama' + (io % 8))}" alt="">` : ''}</div>`; }).join('');
  return h ? `<div class="campo">${h}</div>` : '';
}
function statoTesto() {
  if (S.vince) return S.tf;
  if (S.fase === 'ruoli') return 'Si distribuiscono i ruoli';
  if (S.turno === io) return 'È il tuo turno';
  return `Turno di ${S.g[S.turno]?.n || ''}`;
}
function partita() {
  const d = domanda(); const g = S.g[io]; const mira = bersagliAttivi(d);
  const ord = [...S.ord]; if (io >= 0) while (ord[0] !== io) ord.push(ord.shift());
  const altri = io >= 0 ? ord.slice(1) : ord;
  const sc = S.scena || {}; const viva = !d || S.scena.id !== undefined;
  let simg = sc.c >= 0 && sc.c !== undefined ? ic(sc.c) : (sc.img || '');
  let stx = sc.t || '';
  if (d && d.img && d.tipo !== 'turno') { simg = d.img; }
  const att = S.att.filter((p) => p !== io);
  if (!d && S.att.length && !S.vince) stx = att.length === 1 ? `${S.g[att[0]].n} sta decidendo` : (att.length ? `${att.length} giocatori stanno decidendo` : stx);
  const ev = [S.ev, S.wws].filter(Boolean);
  let h = `<div class="testa"><img class="logo" src="${im('logo')}" alt="BANG!"><div class="stato">${esc(statoTesto())}</div><button id="reg">REGOLE</button></div>
    <div class="altri ${altri.length > 4 ? 'molti' : ''}">${altri.map((p) => giocatore(p, mira)).join('')}</div>${campo(d)}
    <div class="scena">${simg && viva ? `<img class="cx" data-z="${simg}" src="${im(simg)}" alt="">` : ''}<div class="tx"><b>${esc(stx)}</b>${S.log.slice(-4, -1).reverse().map((l) => `<span>${esc(l)}</span>`).join('')}</div>
    ${ev.length ? `<div class="ev">${ev.map((e) => `<img data-z="e_${e}" src="${im('e_' + e)}" alt="">`).join('')}</div>` : ''}</div>`;
  if (io >= 0 && mio) {
    const cg = [...g.j.map((c) => [ic(c), c]), ...g.e.map((e) => ['g_' + e, -1])];
    h += `<div class="io-box ${S.turno === io ? 'turno' : ''} ${mira[io] ? 'mira' : ''}" data-io="1"><img class="f" data-z="${figura(g)}" src="${ritratto(g)}" alt=""><div class="d"><b>${esc(D.pers[g.p].n)}</b>${g.f ? `<span>${g.f === 2 ? 'OMBRA' : 'FANTASMA'}</span>` : (g.w ? vitaHtml(g) : '<span>ELIMINATO</span>')}
      <span>Portata ${g.a || 1}${S.esp.includes('gold') ? ` <img src="${im('t_pepita')}" alt=""> ${g.o}` : ''}${segni(io, g)}</span></div><div class="cg">${cg.map(([n, c]) => `<img data-g="${c}" data-n="${n}" src="${im(n)}" alt="">`).join('')}${cg.map(([, c], i) => (g.cc?.[c] ? `<b class="cb" data-i="${i}">${g.cc[c]}</b>` : '')).join('')}</div><button id="ruolo">RUOLO</button></div>`;
    if (d) {
      let tit = d.tit; let tx = d.t;
      if (d.tipo === 'turno') {
        const l = mosse(d); tx = 'Tocca una carta per giocarla.';
        if (sel && l.length) {
          tit = sel.c !== undefined ? D.tipi[tipo(sel.c)].n : (l[0].img ? nomeImg(l[0].img) : l[0].t);
          tx = Object.keys(mira).length ? 'Tocca un bersaglio in rosso.' : (sel.c !== undefined ? D.tipi[tipo(sel.c)].d : (sel.im ? descrImg(sel.im) : l[0].t));
          if (l.length > 1 && !op) tx = 'Come la usi?';
        }
      }
      h += `<div class="dom perg"><h2>${esc(tit)}</h2><p>${esc(tx)}</p></div>`;
    }
    h += `<div class="mano">${mio.h.length ? mio.h.map((c) => `<img class="c" data-c="${c}" src="${im(ic(c))}" alt="${esc(D.tipi[tipo(c)].n)}">`).join('') : `<div class="vuota">${g.w ? 'Nessuna carta in mano' : 'Sei stato eliminato: guarda come va a finire'}</div>`}</div>`;
    h += comandi(d);
  }
  app.innerHTML = h;
  disponi(d);
  tutti('.g', app, (el) => su(el, () => { const p = Number(el.dataset.p); if (mira[p]) rispondi([mira[p]]); else apriGiocatore(p); }));
  if (mira[io]) su($('.io-box'), () => rispondi([mira[io]]));
  tutti('[data-z]', app, (el) => su(el, () => { if (/^[pl]_/.test(el.dataset.z) && el.classList.contains('f') && mira[io]) { rispondi([mira[io]]); return; } apriCarta(el.dataset.z); }));
  tutti('.campo [data-t]', app, (el) => su(el, () => { const n = el.dataset.t; if (el.classList.contains('puo') && sel?.im !== n) { suona('tocca'); sel = { im: n }; op = ''; disegna(); } else apriCarta(n); }));
  su($('#reg'), apriRegole);
  su($('#ruolo'), () => { finestra = velRuolo; velRuolo(); });
}
function comandi(d) {
  if (!d) return '<div class="com"></div>';
  const l = [];
  if (d.tipo === 'turno') {
    const m = mosse(d);
    if (sel && m.length) {
      for (const o of m) if (!o.b || m.length > 1) l.push([o.k, o.t, o.b ? (op === o.k ? 'rosso' : '') : 'rosso', o.b ? 'op' : 'fai']);
      l.push(['', 'Annulla', 'chiaro', 'annulla']);
    } else {
      const altre = d.opz.filter((o) => o.c === undefined && o.k !== 'fine');
      if (altre.length) l.push(['', altre.length === 1 ? altre[0].t : `Altre mosse (${altre.length})`, 'verde', 'altre']);
      if (d.opz.some((o) => o.k === 'fine')) l.push(['fine', 'Fine del turno', 'rosso', 'fai']);
    }
  } else {
    const testi = d.opz.filter((o) => o.c === undefined && !o.img && o.g === undefined);
    if (testi.length <= 5) for (const o of testi) l.push([o.k, o.t, o.sola ? 'rosso' : '', 'fai']);
    if (d.opz.some((o) => o.c !== undefined)) { const ok = scelte.length >= d.min && scelte.length <= d.max; l.push(['', ok ? 'Conferma' : (d.min === 1 ? 'Scegli una carta' : `Scegli ${d.min} carte`), ok ? 'verde' : 'spento', 'conferma']); }
  }
  return `<div class="com ${l.length > 2 ? 'tanti' : ''}">${l.map(([k, t, s, a]) => `<button data-a="${a}" data-k="${k}" class="${s}" ${s === 'spento' ? 'disabled' : ''}>${esc(t)}</button>`).join('')}</div>`;
}
// misura le carte: la mano sta sempre tutta in larghezza
function disponi(d) {
  const m = $('.mano'); if (!m) return;
  const W = m.clientWidth; const n = mio.h.length; const H = window.innerHeight;
  let ch = Math.round(Math.min(H * (H < 740 ? 0.25 : 0.27), W * 0.62, 330)); m.style.setProperty('--ch', ch + 'px');
  const troppo = app.scrollHeight - app.clientHeight;      // tavolo affollato: si stringe la mano, mai lo schermo che scorre
  if (troppo > 0) { ch = Math.max(84, ch - troppo - 1); m.style.setProperty('--ch', ch + 'px'); }
  const cw = ch * 420 / 653; const passo = n > 1 ? Math.min(cw + 8, (W - cw) / (n - 1)) : 0; const x0 = (W - (passo * (n - 1) + cw)) / 2;
  tutti('.c', m, (el) => {
    const c = Number(el.dataset.c); const i = mio.h.indexOf(c); el.style.left = `${x0 + i * passo}px`; el.style.zIndex = i;
    const puo = d && d.opz.some((o) => o.c === c); const scelta = sel?.c === c || scelte.includes('c' + c);
    if (d) el.classList.add(puo ? 'puo' : 'no'); if (scelta) el.classList.add('su');
    su(el, () => tocca(d, c, puo));
    let t = null; el.addEventListener('pointerdown', () => { t = setTimeout(() => apriCarta(ic(c)), 550); });
    for (const e of ['pointerup', 'pointerleave', 'pointercancel']) el.addEventListener(e, () => clearTimeout(t));
  });
  const cg = $('.io-box .cg'); const l = cg.querySelectorAll('img'); const gh = cg.clientHeight; const gw = gh * 420 / 653;
  const gp = l.length > 1 ? Math.min(gw + 4, (cg.clientWidth - gw) / (l.length - 1)) : 0;
  l.forEach((el, i) => {
    const c = Number(el.dataset.g); el.style.left = `${i * gp}px`; const puo = d && c >= 0 && d.opz.some((o) => o.c === c);
    if (puo) el.classList.add('puo'); if (sel?.c === c && c >= 0 || scelte.includes('c' + c)) el.classList.add('scelta');
    su(el, () => (puo ? tocca(d, c, true) : apriCarta(el.dataset.n)));
  });
  cg.querySelectorAll('.cb').forEach((el) => { el.style.left = `${Number(el.dataset.i) * gp + 2}px`; });
  tutti('.com button', app, (b) => su(b, () => {
    const k = b.dataset.k;
    if (b.dataset.a === 'fai') rispondi([k]);
    else if (b.dataset.a === 'op') { op = k; disegna(); } else if (b.dataset.a === 'annulla') { sel = null; op = ''; disegna(); } else if (b.dataset.a === 'conferma') rispondi([...scelte]);
    else if (b.dataset.a === 'altre') { finestra = altreMosse; altreMosse(); }
  }));
}
function tocca(d, c, puo) {
  if (!puo) { apriCarta(ic(c)); return; }
  suona('tocca');
  if (d.tipo === 'turno') {
    const l = d.opz.filter((o) => o.c === c);
    if (sel?.c === c) { if (l.length === 1 && !l[0].b) { rispondi([l[0].k]); return; } sel = null; } else sel = { c };
    op = '';
  } else {
    const k = 'c' + c;
    if (scelte.includes(k)) scelte = scelte.filter((x) => x !== k); else if (d.max === 1) scelte = [k]; else if (scelte.length < d.max) scelte.push(k);
  }
  disegna();
}

// ------------------------------------------------------------------ finestre
function chiudi() { finestra = null; velo.innerHTML = ''; disegna(); }
function apriCarta(n) {
  finestra = () => {
    velo.innerHTML = `<img class="una" src="${im(n)}" alt="">${descrImg(n) ? `<div class="perg"><h2>${esc(nomeImg(n))}</h2><p>${esc(descrImg(n))}</p></div>` : ''}<div class="piede"><button class="rosso" id="ch">CHIUDI</button></div>`;
    su($('#ch'), chiudi); velo.onclick = chiudi;
  };
  finestra();
}
function griglia(l, larg = 0) {
  const n = l.length; const W = Math.min(window.innerWidth - 24, 760); const H = window.innerHeight * 0.62;
  let col = 1; let w = 0;
  for (let c = 1; c <= n; c++) { const r = Math.ceil(n / c); const x = Math.min((W - (c - 1) * 8) / c, ((H - r * 26) / r) * 420 / 653, larg || 300); if (x > w) { w = x; col = c; } }
  return `<div class="scelta-carte" style="grid-template-columns:repeat(${col},${Math.floor(w)}px)">${l.join('')}</div>`;
}
function apriGiocatore(p) {
  finestra = () => {
    const g = S.g[p]; const r = g.r || (p === io ? mio?.r : '');
    const l = [figura(g), ...(g.x || []).map((x) => 'p_' + x), ...(r ? [(dadi() ? 'q_' : 'r_') + r] : []), ...(g.hh || []).map(ic), ...(g.j || []).map(ic), ...(g.e || []).map((e) => 'g_' + e)];
    velo.innerHTML = `<h2 class="o">${esc(g.n)}</h2><p>${esc((dadi() ? X : D).pers[g.p].n)}: ${esc(abil(g))}</p>${dadi() ? `<div class="schede">${l.map((n) => `<img data-z="${n}" src="${im(n)}" alt="">`).join('')}</div>` : griglia(l.map((n) => `<div data-z="${n}"><img src="${im(n)}" alt=""></div>`))}<div class="piede"><button class="rosso" id="ch">CHIUDI</button></div>`;
    tutti('[data-z]', velo, (e) => su(e, () => apriCarta(e.dataset.z))); su($('#ch'), chiudi); velo.onclick = chiudi;
  };
  finestra();
}
function velRuolo() {
  velo.innerHTML = `<h2 class="o">Il tuo segreto</h2><div class="${dadi() ? 'schede' : 'due'}"><img src="${imRuolo(mio.r)}" alt=""><img src="${im(figura(S.g[io]))}" alt=""></div>
    <div class="perg"><p>${esc((dadi() ? CONSIGLI_DADI : CONSIGLI)[mio.r])}</p></div><div class="piede"><button class="rosso" id="ch">NASCONDI</button></div>`;
  su($('#ch'), chiudi); velo.onclick = chiudi;
}
const CONSIGLI_DADI = {
  sceriffo: 'Tutti sanno chi sei. Osserva chi, potendo scegliere, spara a te e chi ti offre una Birra.',
  vice: 'Difendi lo Sceriffo: una Birra a lui dice chi sei meglio di qualunque discorso.',
  fuorilegge: 'Lo Sceriffo va eliminato. Se siede lontano, cerca la Gatling Gun: colpisce a ogni posto.',
  rinnegato: "Devi restare l'ultimo, con lo Sceriffo da eliminare per ultimo: all'inizio tienilo in vita.",
};
const CONSIGLI = {
  sceriffo: 'Tutti sanno chi sei. Osserva chi ti spara e chi ti difende: se uccidi un tuo Vice perdi tutte le carte.',
  vice: "Difendi lo Sceriffo a ogni costo, ma fallo capire con i fatti: spara a chi spara a lui.",
  fuorilegge: 'Lo Sceriffo deve morire. Avvicinati, procurati un\'arma e colpisci insieme agli altri Fuorilegge.',
  rinnegato: 'Devi restare l\'ultimo, con lo Sceriffo da eliminare per ultimo: fingi di essere un Vice e tieni in equilibrio le due parti.',
};
function altreMosse() {
  const d = domanda(); if (!d) { chiudi(); return; }
  const l = d.opz.filter((o) => o.c === undefined && o.k !== 'fine');
  velo.innerHTML = `<h2 class="o">Altre mosse</h2>${griglia(l.map((o) => `<div data-k="${esc(o.k)}"><img src="${im(o.img)}" alt="">${esc(o.t)}</div>`))}<div class="piede"><button class="chiaro" id="ch">INDIETRO</button></div>`;
  tutti('[data-k]', velo, (e) => su(e, () => { const o = l.find((x) => x.k === e.dataset.k); finestra = null; velo.innerHTML = ''; if (o.b) { sel = { k: o.k }; op = o.k; disegna(); } else rispondi([o.k]); }));
  su($('#ch'), chiudi); velo.onclick = null;
}
// scelte che non stanno in mano: ruolo da guardare, carte scoperte, elenchi lunghi
function scelteGrandi(d) {
  const imgs = d.opz.filter((o) => o.img); const testi = d.opz.filter((o) => o.c === undefined && !o.img && o.g === undefined);
  velo.onclick = null;
  if (d.tipo === 'visto') {
    velo.innerHTML = `<h2 class="o">${esc(d.tit)}</h2><div class="${dadi() ? 'schede' : 'due'}"><img src="${imRuolo(mio.r)}" alt=""><img src="${im(figura(S.g[io]))}" alt=""></div><div class="perg"><p>${esc((dadi() ? CONSIGLI_DADI : CONSIGLI)[mio.r])}</p></div><div class="piede"><button class="rosso" data-r="ok">HO VISTO</button></div>`;
  } else if (imgs.length) {
    const ok = scelte.length >= d.min && scelte.length <= d.max;
    velo.innerHTML = `<h2 class="o">${esc(d.tit)}</h2><p>${esc(d.t)}</p>${(dadi() ? (l) => `<div class="schede scelta-carte">${l.join('')}</div>` : griglia)(imgs.map((o) => `<div data-k="${esc(o.k)}" class="${scelte.includes(o.k) ? 'su' : ''}"><img src="${im(o.img)}" alt="">${esc(o.t)}</div>`))}
      <div class="piede">${testi.map((o) => `<button data-r="${esc(o.k)}">${esc(o.t)}</button>`).join('')}<button class="verde" id="conf" ${ok ? '' : 'disabled'}>${ok ? 'CONFERMA' : (d.max > 1 ? `SCEGLI ${d.min === d.max ? d.min : 'FINO A ' + d.max}` : 'SCEGLI')}</button></div>`;
    tutti('[data-k]', velo, (e) => su(e, () => { const k = e.dataset.k; if (scelte.includes(k)) scelte = scelte.filter((x) => x !== k); else if (d.max === 1) scelte = [k]; else if (scelte.length < d.max) scelte.push(k); suona('tocca'); scelteGrandi(d); }));
    su($('#conf'), () => rispondi([...scelte]));
  } else {
    velo.innerHTML = `<h2 class="o">${esc(d.tit)}</h2><p>${esc(d.t)}</p><div class="griglia">${testi.map((o) => `<button data-r="${esc(o.k)}">${esc(o.t)}</button>`).join('')}</div>`;
  }
  tutti('[data-r]', velo, (b) => su(b, () => rispondi([b.dataset.r])));
}
async function apriRegole() {
  const g = dadi() ? 'dadi' : 'carte'; if (!LIBRI[g]) LIBRI[g] = await (await fetch(g === 'dadi' ? 'dati/regolamento_dadi.json' : 'dati/regolamento.json')).json();
  if (capitolo >= LIBRI[g].length) capitolo = 0;
  finestra = regole; regole();
}
function regole() {
  const REGOLE = REG(); if (!REGOLE) { apriRegole(); return; }
  const c = REGOLE[capitolo];
  let h = ''; let lista = false;
  for (const b of c.b) {
    if (b.l && !lista) { h += '<ul>'; lista = true; } if (!b.l && lista) { h += '</ul>'; lista = false; }
    if (b.h) h += `<h3>${esc(b.h)}</h3>`; else if (b.p) h += `<p>${esc(b.p)}</p>`; else if (b.l) h += `<li>${esc(b.l)}</li>`; else if (b.c) h += `<div class="cc ${b.c[0].slice(0, 2)}">${b.c.map((n) => `<img src="${im(n)}" alt="">`).join('')}</div>`;
  }
  if (lista) h += '</ul>';
  velo.onclick = null;
  velo.innerHTML = `<div class="perg pagine"><div class="giro"><h2>${esc(c.t)}</h2>${h}</div></div><div class="piede"><button id="ind">INDIETRO</button><button id="cap">CAPITOLI</button><button id="av">AVANTI</button></div><div class="piede"><button class="rosso" id="ch">CHIUDI</button></div>`;
  const giro = $('.giro'); const passo = () => $('.pagine').clientWidth - 28 + 32;
  giro.style.columnWidth = ($('.pagine').clientWidth - 28) + 'px';
  const quante = () => Math.max(1, Math.round((giro.scrollWidth + 32) / passo()));
  const muovi = () => { giro.style.transform = `translateX(${-pagina * passo()}px)`; };
  if (pagina < 0) pagina = quante() - 1; muovi();
  su($('#av'), () => { if (pagina < quante() - 1) { pagina++; muovi(); } else if (capitolo < REGOLE.length - 1) { capitolo++; pagina = 0; regole(); } });
  su($('#ind'), () => { if (pagina > 0) { pagina--; muovi(); } else if (capitolo > 0) { capitolo--; pagina = -1; regole(); } });
  su($('#ch'), chiudi);
  su($('#cap'), () => { velo.innerHTML = `<h2 class="o">Capitoli</h2><div class="griglia" style="grid-template-columns:1fr 1fr">${REGOLE.map((r, i) => `<button data-i="${i}">${esc(r.t)}</button>`).join('')}</div>`; tutti('[data-i]', velo, (b) => su(b, () => { capitolo = Number(b.dataset.i); pagina = 0; regole(); })); });
}
function fine() {
  const vinto = io >= 0 && S.vincono.includes(io);
  velo.onclick = null;
  velo.innerHTML = `<h2 class="o" style="font-size:30px">${esc(S.tf)}</h2><p>${esc(S.motivo)}</p><div class="perg"><h2>${io < 0 ? 'Fine della partita' : (vinto ? 'Hai vinto!' : 'Hai perso')}</h2></div>
    <div class="fine-g">${S.ord.map((p) => `<div class="${S.vincono.includes(p) ? 'v' : ''}"><img src="${imRuolo(S.g[p].r)}" alt="">${esc(S.g[p].n)}</div>`).join('')}</div>
    <div class="piede">${S.capo === slot ? '<button class="rosso" id="anc">RIVINCITA</button>' : ''}<button id="ch">GUARDA IL TAVOLO</button></div>`;
  su($('#anc'), () => atto('ancora', '')); su($('#ch'), () => { fineVista = true; chiudi(); });
}

// ------------------------------------------------------------------ il Gioco di dadi: i dadi sono i comandi
let lancioDa = 0;           // quando e' cominciato il lancio in corso: i dadi rotolano una volta sola
function suoniDadi() {
  const s = S.scena; if (!s || s.id === ultimaScena) return; ultimaScena = s.id; if (s.k === 'lancio') lancioDa = Date.now();
  if (s.k === 'lancio' && s.p === io) suona('dadi'); if (s.k === 'sparo' && s.p === io) suona('sparo'); if (s.k === 'indiani') suona('indiani'); if (s.k === 'gatling' && s.p === io) suona('raffica');
  if (s.k === 'danni' && s.l.some((x) => x[0] === io)) { suona('danno'); try { navigator.vibrate?.(250); } catch (e) { /* ok */ } }
}
const frecce = (n) => (n ? `<span class="fr">${`<img src="${im('t_freccia')}" alt="">`.repeat(n)}</span>` : '');
function giocatoreDadi(p, mira, bere) {
  const g = S.g[p]; const dist = mio?.d?.[p];
  return `<div class="g dd ${S.turno === p ? 'turno' : ''} ${g.w ? '' : 'morto'} ${mira[p] ? 'mira' : ''} ${bere ? 'bere' : ''} ${g.r ? 'conr' : ''}" data-p="${p}"><img class="f" src="${ritratto(g)}" alt="">
    <div class="d"><div class="n">${esc(g.n)}</div>
    <div class="riga">${g.w ? `<img class="v1" src="${im('t_vita')}" alt=""><b>${g.v}</b><i>/${g.m}</i>${g.fr ? `<img class="v1 a1" src="${im('t_freccia')}" alt=""><b>${g.fr}</b>` : ''}${dist ? `<span class="dist ${g.r && g.fr ? "stretto" : ""}">${dist === 1 ? "1 posto" : dist + " posti"}</span>` : ''}` : 'ELIMINATO'}</div></div>${g.r ? `<img class="r" src="${imRuolo(g.r)}" alt="">` : ''}</div>`;
}
function dadiHtml(d) {
  const fermi = !S.dadi.length; const s = S.scena || {}; const gira = s.k === 'lancio' && !d && Date.now() - lancioDa < 700;
  return [0, 1, 2, 3, 4].map((i) => {
    const f = fermi ? 'vuoto' : S.dadi[i]; const k = 'd' + i; let c = ''; let t = '';
    if (d?.tipo === 'dadi') { const puo = d.opz.some((o) => o.k === k); const su1 = scelte.includes(k); c = puo ? (su1 ? 'tengo' : 'puo') : 'fermo'; t = puo ? (su1 ? 'TENGO' : 'RITIRO') : 'BLOCCATA'; }
    else if (d?.tipo === 'lancia') c = 'puo'; else if (S.ora === i) c = 'ora'; else if (fermi) c = 'spento'; else if (S.usati[i]) c = 'spento'; else if (S.tenuti.includes(i)) c = 'tenuto';
    if (gira && s.l.includes(i)) c += ' gira';
    const m = S.mire.find((x) => x[0] === i);
    return `<div class="dado ${c}" data-d="${k}" style="--i:${i}"><img src="${im('y_' + f)}" alt="${fermi ? '' : esc(X.facce[f].n)}">${m ? `<img class="bers" src="${ritratto(S.g[m[1]])}" alt="">` : ''}<span>${t}</span></div>`;
  }).join('');
}
function partitaDadi() {
  const d = domanda(); const g = S.g[io]; const mira = bersagliAttivi(d); const bere = d && ['birra', 'kit'].includes(d.tipo);
  const ord = [...S.ord]; if (io >= 0) while (ord[0] !== io) ord.push(ord.shift());
  const altri = io >= 0 ? ord.slice(1) : ord; const att = S.att.filter((p) => p !== io);
  let stx = S.scena?.t || ''; if (S.scena?.k === 'lancio') stx = `${S.g[S.turno].n} tira i dadi`;
  if (!d && att.length && !S.vince) { const n = S.g[att[0]].n; stx = att.length > 1 ? `${att.length} giocatori stanno decidendo` : (S.fase === 'ruoli' ? `${n} guarda il suo ruolo` : `${n} sta decidendo`); }
  let h = `<div class="testa"><img class="logo" src="${logoImg()}" alt="BANG!"><div class="stato">${esc(statoTesto())}</div><button id="reg">REGOLE</button></div>
    <div class="altri ${altri.length > 4 ? 'molti' : ''}">${altri.map((p) => giocatoreDadi(p, mira, bere)).join('')}</div>
    <div class="mucchio ${S.mucchio <= 3 ? 'poche' : ''}">${Array.from({ length: 9 }, (_, i) => `<img class="${i < S.mucchio ? '' : 'no'}" src="${im('t_freccia')}" alt="">`).join('')}<b>${S.lanci ? `Lancio ${S.lanci} di ${S.maxl}` : `${S.mucchio} frecce`}</b></div>
    <div class="piatto"><div class="dadi">${dadiHtml(d)}</div></div>`;
  if (io >= 0 && mio) {
    let tx = d?.t; if (d?.tipo === 'lancia') tx = `Puoi ritirarli, tutti o in parte, fino a ${S.maxl - 1} volte.`; if (d?.tipo === 'mira') tx += ' Tocca un giocatore in rosso.'; if (bere) tx += ' Tocca un giocatore in verde.';
    h += d ? `<div class="dom perg"><h2>${esc(d.tit)}</h2><p>${esc(tx)}</p></div>` : `<div class="dom scuro"><h2>${esc(stx)}</h2><p>${esc(S.log.slice(-3, -1).reverse().join(' '))}</p></div>`;
    h += `<div class="io-box ${S.turno === io ? 'turno' : ''} ${mira[io] ? 'mira' : ''} ${bere ? 'bere' : ''}"><img class="f" data-z="${figura(g)}" src="${ritratto(g)}" alt=""><div class="d"><b>${esc(X.pers[g.p].n)}</b>${g.w ? vitaHtml(g) : '<span>ELIMINATO</span>'}${g.fr ? frecce(g.fr) : `<span>${g.w ? 'Nessuna freccia' : ''}</span>`}</div><p class="ab">${esc(X.pers[g.p].d)}</p><button id="ruolo">RUOLO</button></div>`;
    const l = [];
    if (d?.tipo === 'lancia') l.push(['lancia', 'TIRA I DADI', 'rosso']);
    else if (d?.tipo === 'dadi') { const n = d.opz.filter((o) => o.k !== 'tieni' && !scelte.includes(o.k)).length; l.push(['ritira', n ? `RITIRA ${n === 1 ? '1 DADO' : n + ' DADI'}` : 'NIENTE DA RITIRARE', n ? 'rosso' : 'spento'], ['tieni', 'BASTA COSÌ', 'verde']); }
    else if (d) for (const o of d.opz) if (o.g === undefined && !o.img) l.push([o.k, o.t, o.sola ? 'rosso' : '']);
    h += `<div class="com ${l.length > 2 ? 'tanti' : ''}">${l.map(([k, t, s]) => `<button data-r="${k}" class="${s}" ${s === 'spento' ? 'disabled' : ''}>${esc(t)}</button>`).join('')}</div>`;
  }
  app.innerHTML = h;
  // i dadi piu' grandi possibile: una fila oppure tre e due
  const pt = $('.piatto'); const W = pt.clientWidth - 12; const H = pt.clientHeight - 8; const lab = 20;
  const una = Math.min((W - 32) / 5, H - lab); const due = Math.min((W - 16) / 3, (H - 6) / 2 - lab); const l = Math.max(34, Math.floor(Math.min(170, Math.max(una, due))));
  pt.style.setProperty('--l', l + 'px'); if (due > una) pt.classList.add('due-file');
  tutti('.g', app, (el) => su(el, () => { const p = Number(el.dataset.p); if (mira[p]) rispondi([mira[p]]); else apriGiocatore(p); }));
  if (mira[io]) su($('.io-box'), () => rispondi([mira[io]]));
  tutti('.io-box [data-z]', app, (el) => su(el, () => { if (mira[io]) rispondi([mira[io]]); else apriCarta(el.dataset.z); }));
  tutti('.dado', app, (el) => su(el, () => { const k = el.dataset.d;
    if (d?.tipo === 'lancia') { rispondi(['lancia']); return; }
    if (d?.tipo === 'dadi' && d.opz.some((o) => o.k === k)) { suona('tocca'); scelte = scelte.includes(k) ? scelte.filter((x) => x !== k) : [...scelte, k]; disegna(); return; }
    if (S.dadi.length) apriCarta('y_' + S.dadi[Number(k[1])]); }));
  tutti('.com [data-r]', app, (b) => su(b, () => { const k = b.dataset.r; if (!domanda()) return; rispondi(k === 'ritira' ? d.opz.filter((o) => o.k !== 'tieni' && !scelte.includes(o.k)).map((o) => o.k) : [k]); }));
  su($('#reg'), apriRegole); su($('#ruolo'), () => { finestra = velRuolo; velRuolo(); });
}

// ------------------------------------------------------------------ disegno
function disegna() {
  if (codice.length !== 4) { schermataCodice(); return; }
  if (!rete || !uid || !S) { app.innerHTML = `<div class="ingresso"><img class="logo" src="${im('logo')}" alt="BANG!"><p>Mi collego alla stanza ${esc(codice)}...</p></div>`; return; }
  if (slot < 0) { if (!$('#nome')) schermataNome(); return; }
  if (S.fase === 'menu' || !S.g) { velo.innerHTML = ''; app.innerHTML = `<div class="ingresso"><img class="logo" src="${im('logo')}" alt="BANG!"><div class="perg"><h2>Ciao ${esc(nome)}</h2><p>Aspetta che sulla TV si apra la sala.</p></div></div>`; return; }
  if (S.fase === 'sala') { mio = null; io = -1; fineVista = false; if (finestra !== regole) { velo.innerHTML = ''; finestra = null; } sala(); return; }
  io = S.g.findIndex((g) => g.s === slot);
  mio = null;
  if (io >= 0 && S.seg?.[io]) { try { mio = JSON.parse(svela(S.seg[io], chiave())); } catch (e) { mio = null; } }
  if (mio) { mio.h = mio.h.map(Number); if (mio.q) for (const o of mio.q.opz) if (o.c !== undefined) o.c = Number(o.c); }
  if (!S.vince) fineVista = false;
  const d = domanda();
  if ((d?.id ?? -1) !== vista) {
    vista = d?.id ?? -1; sel = null; op = ''; scelte = d?.tipo === 'dadi' ? S.tenuti.map((i) => 'd' + i).filter((k) => d.opz.some((o) => o.k === k)) : [];
    if (d) { finestra = null; suona(['turno', 'lancia'].includes(d.tipo) ? 'turno' : 'tocca'); try { navigator.vibrate?.(['turno', 'lancia'].includes(d.tipo) ? [60, 60, 60] : 90); } catch (e) { /* ok */ } }
  }
  if (dadi()) { suoniDadi(); partitaDadi(); if (S.vince && !fineVista) { fine(); return; } if (finestra) { finestra(); return; } if (d && (d.tipo === 'visto' || d.tipo === 'pers')) scelteGrandi(d); else velo.innerHTML = ''; return; }
  if (S.scena && S.scena.id !== ultimaScena) { ultimaScena = S.scena.id; if (S.scena.k === 'bang' && S.scena.a === io) suona('sparo'); if (S.scena.k === 'danno' && S.scena.p === io) { suona('danno'); try { navigator.vibrate?.(250); } catch (e) { /* ok */ } } }
  partita();
  if (S.vince && !fineVista) { fine(); return; }
  if (finestra) { finestra(); return; }
  if (d && (d.tipo === 'visto' || d.opz.some((o) => o.img && d.tipo !== 'turno') || (d.tipo !== 'turno' && d.opz.filter((o) => o.c === undefined && o.g === undefined).length > 5))) scelteGrandi(d);
  else velo.innerHTML = '';
}
window.addEventListener('resize', () => { if (S && slot >= 0) disegna(); });

// ------------------------------------------------------------------ avvio
async function avvia() {
  if (codice.length !== 4) { schermataCodice(); return; }
  disegna();
  try {
    if (!D) { [D, X] = await Promise.all(['dati/carte.json', 'dati/dadi.json'].map(async (f) => (await fetch(f)).json())); }
    if (!rete) { const r = creaRete(); uid = await r.init(); rete = r; }
  } catch (e) { console.error(e); codice = ''; schermataCodice('Non riesco a collegarmi: controlla la connessione e riprova.'); return; }
  const host = await rete.get(`${RADICE}/${codice}/host`).catch(() => null);
  if (!host) { codice = ''; schermataCodice('Stanza non trovata: controlla il codice sulla TV.'); return; }
  rete.on(`${RADICE}/${codice}/seats`, (v) => {
    posti = v || {}; let t = -1;
    for (const k of Object.keys(posti)) if (posti[k]?.uid === uid) t = Number(k);
    if (t >= 0 && !nome) nome = posti[t].name || '';
    if (t !== slot) { slot = t; disegna(); }
  });
  rete.on(`${RADICE}/${codice}/game`, (v) => {
    window.LUNGO = Math.max(window.LUNGO || 0, String(v || '').length);
    try { S = typeof v === 'string' ? JSON.parse(v) : null; } catch (e) { S = null; }
    if (!S) S = { fase: 'menu' };
    disegna();
  });
  document.addEventListener('pointerdown', sbloccaAudio, { once: true });
  document.addEventListener('visibilitychange', async () => { if (document.visibilityState === 'visible') { try { await navigator.wakeLock?.request('screen'); } catch (e) { /* ok */ } } });
  try { await navigator.wakeLock?.request('screen'); } catch (e) { /* ok */ }
}
avvia();
