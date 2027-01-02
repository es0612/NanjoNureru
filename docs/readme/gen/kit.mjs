// README の絵を作る道具。アプリごとの絵は gen.mjs にある。
// 1 つの絵を 4 つの幅 × 明暗で書き出し、README.md の中の絵のタグも入れ替える
import { createRequire } from 'node:module'
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
const require = createRequire(import.meta.url), ot = require('opentype.js')
export const r1 = n => +n.toFixed(1)
export const TIERS = { narrow: 324, compact: 460, mid: 620, '': 838 }
// 幅ごとに値を選ぶ（838, 620, 460, 324 の順に渡す）
export const pick = (w, l, m, s, n) => w >= 800 ? l : w >= 600 ? m : w >= 400 ? s : n

// ---- 文字は輪郭にする（端末の書体に左右されない）。faces = { 太さの名前: ['パッケージ名', 'ファイル名の頭', '太さ'] }
export const typeset = faces => {
  const F = {}
  for (const [k, [pkg, file, w]] of Object.entries(faces)) {
    const b = readFileSync(require.resolve(`@expo-google-fonts/${pkg}/${w}/${file}_${w}.ttf`))
    F[k] = ot.parse(b.buffer.slice(b.byteOffset, b.byteOffset + b.byteLength))
  }
  const W = (s, z, w) => F[w].getAdvanceWidth(s, z)
  const text = (s, x, y, z, fill, w, a = 's', extra = '') => {
    for (const c of s) if (c !== ' ' && F[w].charToGlyphIndex(c) === 0) throw new Error(`字がない: ${c}`)
    return `<path fill="${fill}"${extra} d="${rel(F[w].getPath(s, a === 'm' ? x - W(s, z, w) / 2 : a === 'e' ? x - W(s, z, w) : x, y, z).commands)}"/>\n`
  }
  return { W, text, mid: (s, x, y, z, f, w) => text(s, x - W(s.replace(/[、。]$/, ''), z, w) / 2, y, z, f, w) }
}
// 輪郭を 0.1px 刻みの相対座標で書く（ファイルを小さくする）
const rel = cs => { let X = 0, Y = 0, o = ''; const q = n => Math.round(n * 10), f = n => String(n / 10).replace(/^(-?)0\./, '$1.'), j = a => a.map(f).reduce((s, v) => s + (s && v[0] !== '-' ? ' ' : '') + v, '')
  for (const c of cs) { if (c.type === 'Z') { o += 'z'; continue }
    const x = q(c.x), y = q(c.y), d = c.type === 'Q' ? [q(c.x1) - X, q(c.y1) - Y, x - X, y - Y] : c.type === 'C' ? [q(c.x1) - X, q(c.y1) - Y, q(c.x2) - X, q(c.y2) - Y, x - X, y - Y] : [x - X, y - Y]
    if (c.type === 'M') o += 'M' + j([x, y]); else if (d.some(v => v)) o += c.type.toLowerCase() + j(d)
    X = x; Y = y } return o }

// ---- 形
export const rr = (x, y, w, h, r, fill, extra = '') => `<rect x="${r1(x)}" y="${r1(y)}" width="${r1(w)}" height="${r1(h)}" rx="${r1(Math.min(r, w / 2, h / 2))}" fill="${fill}"${extra}/>\n`
export const circ = (x, y, r, fill, extra = '') => `<circle cx="${r1(x)}" cy="${r1(y)}" r="${r1(r)}" fill="${fill}"${extra}/>\n`
export const oval = (x, y, a, b, fill, extra = '') => `<ellipse cx="${r1(x)}" cy="${r1(y)}" rx="${r1(a)}" ry="${r1(b)}" fill="${fill}"${extra}/>\n`
export const line = (d, stroke, sw, extra = '') => `<path d="${d}" fill="none" stroke="${stroke}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round"${extra}/>\n`
export const shape = (d, fill, extra = '') => `<path d="${d}" fill="${fill}"${extra}/>\n`
export const at = (x, y, inner, s = 1, r = 0) => `<g transform="translate(${r1(x)} ${r1(y)})${r ? ` rotate(${r1(r)})` : ''}${s !== 1 ? ` scale(${+s.toFixed(3)})` : ''}">\n${inner}</g>\n`
export const star = (x, y, R, fill, extra = '') => shape(Array.from({ length: 10 }, (_, i) => { const a = -Math.PI / 2 + i * Math.PI / 5, q = i % 2 ? R * .46 : R; return `${i ? 'L' : 'M'}${r1(x + q * Math.cos(a))} ${r1(y + q * Math.sin(a))}` }).join('') + 'z', fill, ` stroke="${fill}" stroke-width="${r1(R * .22)}" stroke-linejoin="round"${extra}`)
export const check = (x, y, s, c, sw) => line(`M${r1(x - s)} ${r1(y)}l${r1(s * .7)} ${r1(s * .7)}l${r1(s * 1.25)} ${r1(-s * 1.4)}`, c, sw)
export const picture = (file, x, y, w, h, extra = '') => `<image x="${r1(x)}" y="${r1(y)}" width="${r1(w)}" height="${r1(h)}" href="data:image/${file.endsWith('.png') ? 'png' : 'jpeg'};base64,${readFileSync(file).toString('base64')}"${extra}/>\n`

// ---- 動き。1 つのループの秒と値で書く。stop を渡すと、その秒の止まった絵を出す（コマの確認用）
export class Motion {
  constructor(loop, stop) { this.loop = loop; this.at = stop; this.css = ''; this.n = 0 }
  // keys: [[秒, { o: 不透明度, x, y, s: 大きさ, r: 角度 }], ...]。cx, cy は大きさと角度の中心
  g(keys, inner, cx = 0, cy = 0, hide = false) {
    const L = this.loop, d = { o: 1, x: 0, y: 0, s: 1, r: 0 }, ks = keys.map(([t, v]) => [t, { ...d, ...v }]).sort((a, b) => a[0] - b[0])
    if (ks[0][0] > 0) ks.unshift([0, ks[0][1]])
    if (ks.at(-1)[0] < L) ks.push([L, ks.at(-1)[1]])
    const wrap = attr => cx || cy ? `<g transform="translate(${r1(cx)} ${r1(cy)})"><g${attr}><g transform="translate(${r1(-cx)} ${r1(-cy)})">\n${inner}</g></g></g>\n` : `<g${attr}>\n${inner}</g>\n`
    if (this.at != null) {
      const i = Math.max(0, ks.findLastIndex(k => k[0] <= this.at)), a = ks[i], b = ks[Math.min(i + 1, ks.length - 1)]
      const u = b[0] > a[0] ? (this.at - a[0]) / (b[0] - a[0]) : 0, m = k => +(a[1][k] + (b[1][k] - a[1][k]) * u).toFixed(3)
      return wrap(` opacity="${m('o')}" transform="translate(${m('x')} ${m('y')}) rotate(${m('r')}) scale(${m('s')})"`)
    }
    const c = 'a' + this.n++, rot = ks.some(k => k[1].r), sc = ks.some(k => k[1].s !== 1), op = ks.some(k => k[1].o !== 1)
    this.css += `.${c}{animation-name:${c}}@keyframes ${c}{${ks.map(([t, v]) => `${+(t / L * 100).toFixed(2)}%{${op ? `opacity:${v.o};` : ''}transform:translate(${r1(v.x)}px,${r1(v.y)}px)${rot ? ` rotate(${r1(v.r)}deg)` : ''}${sc ? ` scale(${v.s})` : ''}}`).join('')}}\n`
    return wrap(` class="m ${c}${hide ? ' off' : ''}"`)
  }
  // a から b 秒のあいだだけ見せる。rest は、動きを止めた人に見せるか
  show(spans, inner, rest, e = .12) {
    const L = this.loop, keys = [[0, { o: spans.some(([a]) => a <= 0) ? 1 : 0 }]]
    for (const [a, b] of spans) { if (a > 0) keys.push([a, { o: 0 }], [a + e, { o: 1 }]); if (b < L) keys.push([b, { o: 1 }], [b + e, { o: 0 }]) }
    return this.g(keys, inner, 0, 0, !rest)
  }
  // a 秒にぽんと出て b 秒に消える
  pop(a, b, inner, cx, cy, rest = false) {
    const ks = a <= 0 ? [[0, {}]] : [[0, { o: 0, s: .4 }], [a, { o: 0, s: .4 }], [a + .2, { s: 1.14 }], [a + .4, {}]]
    if (b < this.loop) ks.push([b, {}], [b + .18, { o: 0 }], [this.loop, { o: 0, s: a <= 0 ? 1 : .4 }])
    return this.g(ks, inner, cx, cy, !rest)
  }
  style() { return this.at != null || !this.css ? '' : `<style>\n.m{animation-duration:${this.loop}s;animation-iteration-count:infinite;animation-timing-function:ease-in-out}\n${this.css}.off{opacity:0}@media (prefers-reduced-motion:reduce){.m{animation:none}}\n</style>\n` }
}
export const svg = (w, h, m, body) => `<svg xmlns="http://www.w3.org/2000/svg" width="${r1(w)}" height="${r1(h)}" viewBox="0 0 ${r1(w)} ${r1(h)}">\n${m?.style() ?? ''}${body}</svg>\n`

// ---- 手順の札 3 枚。広いと横、せまいと縦に並べる。art(px, py, k) は札の絵
export const steps = (w, m, { text, mid }, items, c) => {
  const cols = w >= 600, g = cols ? 14 : 12, cw = cols ? (w - g * 2) / 3 : w, ch = cols ? pick(w, 226, 222) : 124
  let b = ''
  items.forEach((f, i) => {
    const x = cols ? i * (cw + g) : 0, y = cols ? 0 : i * (ch + g), pw = cols ? cw : w * .42, tz = pick(w, 21, 17.5, 19, 17), dz = pick(w, 15, 13.5, 14.5, 13.5)
    b += rr(x + 1, y + 1, cw - 2, ch - 2, c.r ?? 18, c.card, c.line ? ` stroke="${c.line}" stroke-width="2"` : '')
    b += f.art(x + pw / 2, cols ? y + 66 : y + ch / 2, cols ? 1 : w >= 400 ? .9 : .78)
    if (cols) { b += text(f.t, x + cw / 2, y + 152, tz, c.ink, c.w1, 'm'); f.d.forEach((s, j) => b += mid(s, x + cw / 2, y + 179 + j * 22, dz, c.sub, c.w2)) }
    else { const tx = x + w * .44; b += text(f.t, tx, y + 42, tz, c.ink, c.w1); f.d.forEach((s, j) => b += text(s, tx, y + 69 + j * 22, dz, c.sub, c.w2)) }
  })
  return [b, cols ? ch : ch * 3 + g * 2]
}

// ---- ストアへのボタン（Apple の公式バッジではなく、自前の絵）
export const storeButton = ({ text, W }, s, bg, fg, w8) => { const z = 17, w = Math.ceil(W(s, z, w8) + 66), h = 46
  return svg(w, h, null, rr(0, 0, w, h, 23, bg) + text(s, 24, 29, z, fg, w8) + line(`M${w - 30} 17l6 6l-6 6`, fg, 3.2)) }

// ---- README に入れるタグ。幅とテーマは同じ source に書かない（GitHub がテーマつきの条件を丸ごと書き換えるため）
const D = 'docs/readme'
const HIDE = { narrow: '(min-width: 481px)', compact: '(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)', mid: '(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)', '': '(max-width: 1265px)' }
const pic = (f, alt, hide, full) => `<picture>${hide ? `<source media="${hide}" srcset="${D}/hide.svg" width="0" height="0">` : ''}<source media="(prefers-color-scheme: dark)" srcset="${D}/${f}-dark.svg"><img src="${D}/${f}-light.svg"${full ? ' width="100%"' : ''} align="absbottom" alt="${alt}"></picture>`
const photo = (f, alt) => `<picture><source media="(max-width: 667px)" srcset="${D}/${f}-tall.webp"><img src="${D}/${f}.webp" width="100%" alt="${alt}"></picture>`

// figs: { 名前: [描く関数(幅, テーマ, 秒), ループの秒] }、heads: [[名前, 見出し]]、alt: { 名前: 読み上げの文 }、photos: { 名前: 読み上げの文 }
export const build = ({ figs, heads, head, store, storeText, alt, photos = {} }) => {
  const tag = f => f === 'store' ? pic(f, storeText) : f in photos ? photo(f, photos[f]) : f.startsWith('h-') ? pic(f, heads.find(h => 'h-' + h[0] === f)[1])
    : Object.keys(TIERS).map(k => pic(k ? `${f}-${k}` : f, k ? '' : alt[f], HIDE[k], !!k)).join('')
  const md = 'README.md', out = process.argv[2] ?? D; mkdirSync(out, { recursive: true }); let n = 0, size = 0
  const put = (f, s) => { writeFileSync(join(out, f), s); n++; size += s.length }
  for (const th of ['light', 'dark']) {
    for (const [f, [fn]] of Object.entries(figs)) for (const [k, w] of Object.entries(TIERS)) put(`${f}${k && '-' + k}-${th}.svg`, fn(w, th))
    heads.forEach(([id], i) => put(`h-${id}-${th}.svg`, head(i, th)))
    if (store) put(`store-${th}.svg`, store(th))
  }
  put('hide.svg', '<svg xmlns="http://www.w3.org/2000/svg" width="0" height="0"/>\n')
  // README.md の <!-- 絵:名前 --> から <!-- /絵 --> までを入れ替える
  if (existsSync(md)) writeFileSync(md, readFileSync(md, 'utf8').replace(/<!-- 絵:([\w-]+) -->[^]*?<!-- \/絵 -->/g, (_, f) => `<!-- 絵:${f} -->${tag(f)}<!-- /絵 -->`))
  console.log(`${n} 枚 / ${Math.round(size / 1024)} KB → ${out}`)
}
