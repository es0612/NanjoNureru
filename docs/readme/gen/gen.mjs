// なん畳ぬれる？ の README の絵: node docs/readme/gen/gen.mjs（リポジトリの一番上で流す）
// npm i --no-save opentype.js @expo-google-fonts/m-plus-rounded-1c
// 部屋の写真は使わず、アプリの画面と同じ図形（畳・しぶき）だけで描く。文や数字は DATA だけを直す
import { Motion, at, build, circ, line, oval, pick, r1, rr, shape, steps, storeButton, svg, typeset } from './kit.mjs'
const { W, text, mid } = typeset({ 9: ['m-plus-rounded-1c', 'MPLUSRounded1c', '900Black'], 7: ['m-plus-rounded-1c', 'MPLUSRounded1c', '700Bold'] })

// ---- 中身（出どころ: TitleView.swift、ResultView.swift、Tatami.swift の 1 畳 = 1.62 m²、ストアの文）
const DATA = {
  name: ['なん畳', 'ぬれる？'], tatami: 1.62, run: [0, .6, 1.4, 2.3, 3.4], best: 'しん きろく！',
  steps: [['うつす', ['カメラで、床や壁を', 'ゆっくり映す']], ['ぬる', ['60 秒。押している', 'あいだペンキが飛ぶ']], ['畳で出る', ['ぬれた広さが、', '畳の数になる']]],
}
// ---- 色（AppPalette.swift と同じ）
const C = { page: '#fff1cc', ink: '#1f3327', soft: '#4f5f4c', edge: '#3f6b4a', mat: '#d3d78c', ml: '#bcc274', pink: '#ff3f8f', cyan: '#2fc7dd', lime: '#8fd42a', orange: '#ffab1f', btn: '#e0246f' }
const PAINT = [C.pink, C.cyan, C.orange, C.lime]
const T = { light: { ink: C.ink, sub: C.soft, card: C.page, line: '#e6d5a2', shade: 0 }, dark: { ink: '#fff1cc', sub: '#d3cba9', card: '#24332a', line: '#4b6450', shade: .28 } }

// 畳 1 枚（TatamiDrawing.swift と同じ描き方）
const tatami = (x, y, w, h, e, sp) => { const v = h >= w; let d = ''; for (let o = sp; o < (v ? h : w); o += sp) d += v ? `M${r1(x)} ${r1(y + o)}h${r1(w)}` : `M${r1(x + o)} ${r1(y)}v${r1(h)}`
  return rr(x, y, w, h, 0, C.mat) + `<path d="${d}" stroke="${C.ml}"/>\n` + (v ? rr(x, y, e, h, 0, C.edge) + rr(x + w - e, y, e, h, 0, C.edge) : rr(x, y, w, e, 0, C.edge) + rr(x, y + h - e, w, e, 0, C.edge)) }
// ペンキのしぶき（SplatShape.swift と同じ形。同じ番号なら同じ形）
const splat = (x, y, r, seed, c, drops = 0, extra = '') => {
  let st = seed * 7919 + 3, d = ''; const nx = () => (st = st * 16807 % 2147483647) / 2147483647
  const o = (a, b, q) => d += `M${r1(a - q)} ${r1(b)}a${r1(q)} ${r1(q)} 0 1 0 ${r1(q * 2)} 0a${r1(q)} ${r1(q)} 0 1 0 ${r1(-q * 2)} 0z`
  o(x, y, r * .8)
  for (let i = 0; i < 9; i++) { const a = (i + (nx() - .5) * .55) / 9 * 2 * Math.PI, s = r * (.2 + nx() * .17), k = r * (.7 + nx() * .24); o(x + Math.cos(a) * k, y + Math.sin(a) * k, s) }
  for (let i = 0; i < drops; i++) { const a = nx() * 2 * Math.PI, k = r * (1.24 + nx() * .4), s = r * (.04 + nx() * .08); o(x + Math.cos(a) * k, y + Math.sin(a) * k, s) }
  return shape(d, c, extra)
}
const drop = (x, y, s, c) => shape(`M${r1(x)} ${r1(y - s)}c${r1(s * .3)} ${r1(s * .5)} ${r1(s * .68)} ${r1(s * .85)} ${r1(s * .68)} ${r1(s * 1.3)}a${r1(s * .68)} ${r1(s * .68)} 0 1 1 ${r1(-s * 1.36)} 0c0 ${r1(-s * .45)} ${r1(s * .38)} ${r1(-s * .8)} ${r1(s * .68)} ${r1(-s * 1.3)}z`, c)
// ペンキが下から満ちる畳の並び。prog: [[秒, 畳の数], ...]
const mats = (m, x, y, mw, gap, n, prog, id) => { let b = ''; const mh = mw * 2
  for (let i = 0; i < n; i++) { const X = x + i * (mw + gap), fill = v => Math.min(Math.max(v - i, 0), 1), last = fill(prog.at(-1)[1]), base = PAINT[i % 4], low = mh * (1 - last)
    let p = rr(X - 2, y + (last < 1 ? mw * .1 : -2), mw + 4, mh * 1.3, 0, base)
    if (last < 1) for (const [k, q] of [.12, .5, .88].entries()) p += splat(X + mw * q, y + mw * .2, mw * .2, i + k * 3 + 1, base)
    p += splat(X + mw * .25, y + mh * (i % 2 ? .7 : .28), mw * .34, i * 5 + 4, PAINT[(i + 1) % 4], 4) + splat(X + mw * .8, y + mh * (i % 2 ? .24 : .8), mw * .22, i * 3 + 9, PAINT[(i + 3) % 4], 3)
    b += tatami(X, y, mw, mh, mw * .12, Math.max(mw * .08, 3)) + `<clipPath id="${id}${i}"><rect x="${r1(X)}" y="${r1(y)}" width="${r1(mw)}" height="${r1(mh)}"/></clipPath><g clip-path="url(#${id}${i})"><g transform="translate(0 ${r1(low)})">\n`
      + m.g(prog.map(([s, v]) => [s, { y: mh * (1 - fill(v)) - low + (fill(v) ? 0 : mw * .3) }]), p) + '</g></g>\n' }
  return b }

// ---- 冒頭の絵: ペンキが落ちるたびに、畳がぬれて数が増える
function hero(w, th, stop) {
  const t = T[th], m = new Motion(15, stop), side = w >= 600, H = pick(w, 340, 262, 540, 452), N = DATA.run
  // 床。向きを変えて並べた畳
  const u = pick(w, 168, 132, 156, 124); let f = ''
  for (let j = -1; j < 5; j++) for (let i = -1; i < 7; i++) { const x = i * (u + 2), y = j * (u + 2); if ((i + j) % 4 === 0) f += tatami(x, y, u * 2 + 2, u, u * .045, 5); if (((i + j) % 4 + 4) % 4 === 2) f += tatami(x, y, u, u * 2 + 2, u * .045, 5) }
  const cw = pick(w, 384, 292, 400, 284), ch = pick(w, 276, 214, 284, 218), cx = side ? w - cw - pick(w, 34, 22) : (w - cw) / 2, cy = side ? (H - ch) / 2 + pick(w, 10, 8) : H - ch - pick(w, 0, 0, 26, 20)
  const R = pick(w, 158, 118, 122, 98), sx = side ? (cx - 6) / 2 + 4 : w / 2, sy = side ? H / 2 : R * 1.02
  let b = `<clipPath id="c"><rect width="${w}" height="${H}" rx="18"/></clipPath><g clip-path="url(#c)">\n` + rr(0, 0, w, H, 0, C.mat) + f + (t.shade ? rr(0, 0, w, H, 0, '#0b1a12', ` opacity="${t.shade}"`) : '')
  // 床に落ちるペンキ。落ちるたびに数が増える
  const hit = [4.4, 5.5, 6.6, 7.8], px = side ? [[.04, .12], [.45, .9], [.97, .1], [.06, .93]] : [[.05, .07], [.96, .4], [.94, .05], [.04, .44]]
  px.forEach(([a, c], i) => { const r = pick(w, 44, 34, 40, 32) * [1, .9, 1.1, 1.15][i], x = w * a, y = H * c
    b += m.g([[0, {}], [3, {}], [3.3, { o: 0 }], [hit[i] - .02, { o: 0, s: .2 }], [hit[i] + .16, { s: 1.16 }], [hit[i] + .34, {}]], splat(x, y, r, [15, 8, 21, 3][i], [C.orange, C.cyan, C.lime, C.pink][i], 5), x, y) })
  // 名前
  b += m.g([[0, {}], [hit[0], {}], [hit[0] + .15, { s: 1.03 }], [hit[0] + .4, {}], [hit[2], {}], [hit[2] + .15, { s: 1.03 }], [hit[2] + .4, {}]], splat(sx, sy, R, 29, C.pink) + text(DATA.name[0], sx, sy - R * .02, R * .44, '#ffffff', 9, 'm') + mid(DATA.name[1], sx, sy + R * .4, R * .36, '#ffffff', 9), sx, sy)
  // 結果の札
  const pad = pick(w, 24, 18, 26, 18), gap = pick(w, 10, 8, 10, 8), mw = (cw - pad * 2 - gap * 3) / 4 * .76, mx = cx + (cw - mw * 4 - gap * 3) / 2, my = cy + pad * 1.45
  b += rr(cx, cy + 6, cw, ch, 26, '#0b1a12', ' opacity=".22"') + rr(cx, cy, cw, ch, 26, C.page)
  const full = N.at(-1), prog = [[0, full], [3, full], [3.5, 0], ...hit.flatMap((s, i) => [[s, N[i]], [s + .7, N[i + 1]]]), [15, full]]
  b += mats(m, mx, my, mw, gap, 4, prog, 'm')
  const nz = pick(w, 76, 56, 78, 58), ny = my + mw * 2 + nz * .98, uz = nz * .42, nw = W('3.4', nz, 9), tw = nw + 8 + W('畳ぶん', uz, 9), nx = cx + cw / 2 - tw / 2
  N.forEach((v, i) => { const end = i === 4, a = i ? hit[i - 1] + .2 : 3.2; b += m.show(end ? [[0, 3.05], [a, 15]] : [[a, hit[i] + .08]], text(v.toFixed(1), nx + nw, ny, nz, C.ink, 9, 'e'), end, .1) })
  b += text('畳ぶん', nx + nw + 8, ny, uz, C.ink, 9)
  const mz = pick(w, 15.5, 12.5, 16, 13)
  // m の右上の 2 は小さく描く
  { const s1 = (full * DATA.tatami).toFixed(2) + ' m', s2 = ' を 60 秒で', all = W(s1, mz, 7) + mz * .5 + W(s2, mz, 7), q = cx + cw / 2 - all / 2, y = ny + mz * 1.75
    b += m.show([[0, 3.05], [hit[3] + .2, 15]], text(s1, q, y, mz, C.ink, 7) + text('2', q + W(s1, mz, 7) + 1, y - mz * .38, mz * .62, C.ink, 7) + text(s2, q + W(s1, mz, 7) + mz * .5, y, mz, C.ink, 7), true) }
  // しんきろく
  const bz = pick(w, 20, 15.5, 21, 16.5), bw = W(DATA.best, bz, 9) + bz * 2.1, bx = cx + cw - bw / 2 + pick(w, 8, 8, 4, 4), by = cy - pick(w, 4, 3, 6, 3)
  b += m.g([[0, {}], [3, {}], [3.2, { o: 0 }], [8.7, { o: 0, s: .4 }], [8.95, { s: 1.18 }], [9.2, {}]], `<g transform="rotate(-4 ${r1(bx)} ${r1(by)})">` + splat(bx - bw * .42, by, bz * 1.15, 61, C.orange) + splat(bx + bw * .42, by, bz * 1.05, 15, C.orange) + rr(bx - bw / 2, by - bz * .95, bw, bz * 1.9, bz, C.orange) + text(DATA.best, bx, by + bz * .36, bz, C.ink, 9, 'm') + '</g>\n', bx, by)
  return svg(w, H, m, b + '</g>\n')
}

// ---- あそびかたの 3 枚
function play(w, th, stop) {
  const t = T[th], m = new Motion(8, stop)
  const art = [
    (x, y, k) => { // 部屋のかどをうつす iPhone
      const pw = 60 * k, ph = 92 * k, X = x - pw / 2, Y = y - ph / 2 - 4 * k, id = `r${Math.round(x)}${Math.round(y)}`
      const room = shape(`M${r1(x - 90 * k)} ${r1(Y - 20)}h${r1(180 * k)}v${r1(ph + 60)}h${r1(-180 * k)}z`, '#e9e2d3') + shape(`M${r1(x)} ${r1(Y + ph * .5)}L${r1(x - 95 * k)} ${r1(Y + ph * .98)}v60h${r1(190 * k)}v-60z`, '#b99a72') + line(`M${r1(x)} ${r1(Y - 10)}V${r1(Y + ph * .5)}L${r1(x - 95 * k)} ${r1(Y + ph * .98)}M${r1(x)} ${r1(Y + ph * .5)}L${r1(x + 95 * k)} ${r1(Y + ph * .98)}`, '#ffffff', 2.5)
      return rr(X - 5 * k, Y - 5 * k, pw + 10 * k, ph + 10 * k, 14 * k, '#14241b', th === 'dark' ? ' stroke="#9db39f" stroke-width="2"' : '') + `<clipPath id="${id}"><rect x="${r1(X)}" y="${r1(Y)}" width="${r1(pw)}" height="${r1(ph)}" rx="${r1(9 * k)}"/></clipPath><g clip-path="url(#${id})">\n` + m.g([[0, { x: -14 * k }], [2.4, { x: 14 * k }], [4, { x: 14 * k }], [6.6, { x: -14 * k }]], room) + '</g>\n'
        + circ(x, y - 4 * k, 9 * k, 'none', ` stroke="#fff" stroke-width="${r1(3 * k)}"`) + circ(x, y - 4 * k, 2 * k, '#fff') },
    (x, y, k) => { // 長押しのボタンから飛ぶペンキ
      const Y = y + 22 * k; let s = ''
      ;[[-54, -46, C.cyan, 8], [0, -62, C.orange, 21], [54, -44, C.lime, 15]].forEach(([a, c, col, sd], i) => { const g = 1 + i * 1.5
        s += m.g([[0, {}], [.3, {}], [.5, { o: 0 }], [g + .35, { o: 0, s: .3 }], [g + .5, { s: 1.15 }], [g + .7, {}], [7.6, {}]], splat(x + a * k, Y + c * k, 16 * k, sd, col, 4), x + a * k, Y + c * k)
        s += m.g([[0, { o: 0 }], [g - .01, { o: 0 }], [g, {}], [g + .35, { x: a * k, y: c * k, s: .6 }], [g + .36, { o: 0, x: a * k, y: c * k }], [8, { o: 0 }]], circ(x, Y, 6 * k, col), x, Y, true) })
      return s + m.g([[0, {}], [.7, {}], [.85, { s: .92 }], [4.8, { s: .92 }], [5, {}]], splat(x, Y, 28 * k, 52, C.btn, 0) + drop(x, Y - 3 * k, 13 * k, '#ffffff'), x, Y) },
    (x, y, k) => { const mw = 34 * k, g = 6 * k, X = x - (mw * 3 + g * 2) / 2; return mats(m, X, y - mw - 4 * k, mw, g, 3, [[0, 2.3], [1, 2.3], [1.3, 0], [2, 0], [5, 2.3], [8, 2.3]], `p${Math.round(x)}${Math.round(y)}`) },
  ]
  const [b, H] = steps(w, m, { text, mid }, DATA.steps.map(([n, d], i) => ({ t: n, d, art: art[i] })), { card: t.card, line: t.line, ink: t.ink, sub: t.sub, w1: 9, w2: 7, r: 22 })
  return svg(w, H, m, b)
}

// ---- 見出し: 畳にペンキ（アイコンと同じ）
export const heads = [['play', 'あそびかた'], ['score', 'スコアは、畳の数']]
export function head(i, th, stop) {
  const t = T[th], m = new Motion(5, stop), z = 21.5, s = heads[i][1], c = [C.pink, C.cyan][i]
  return svg(Math.ceil(58 + W(s, z, 9) + 2), 46, m, at(23, 23, tatami(-12, -20, 24, 40, 3.2, 3.2), 1, 8) + m.g([[0, {}], [2.4, {}], [2.6, { s: .2, o: 0 }], [3, { s: .2, o: 0 }], [3.2, { s: 1.2 }], [3.4, {}]], splat(28, 21, 12.5, 29 + i, c, 3), 28, 21) + text(s, 56, 32, z, t.ink, 9))
}
export const store = th => storeButton({ text, W }, 'App Store でなん畳ぬれる？を見る', C.btn, '#ffffff', 9)
export const FIGS = { hero: [hero, 15], play: [play, 8] }

if (process.argv[1]?.endsWith('gen.mjs')) build({ figs: FIGS, heads, head, store, storeText: 'App Store でなん畳ぬれる？を見る',
  alt: { hero: `なん畳ぬれる？ ペンキが落ちるたびに畳がぬれて、0.0 から ${DATA.run.at(-1)} 畳ぶんまで増える`, play: DATA.steps.map(([n, d], i) => `${i + 1}. ${n}: ${d.join('')}`).join('。') } })
