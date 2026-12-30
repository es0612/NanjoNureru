// ストア画像 4 枚（1206x2622）と、横に並べた見本（overview.png）を作る。
//   node store/screenshots/compose.mjs <フォント.ttf> <出力先> [床をぬる画面] [壁をぬる画面] [結果の画面] [撮るの後の画面] [共有の画像]
// 画面は iPhone のスクリーンショット（1206x2622）。家の中が写るので、画面も出力も git に入れない。省いた所は仮の絵になる。
// フォントは M PLUS Rounded 1c Black（store/font/README.md）。結果の札の位置は CARD（画面の中の割合: 左,上,右,下）で合わせる。
// Mac では PLAYWRIGHT=<playwright-core のフォルダ> CHROME=<Chrome の実行ファイル> を渡せば、追加のブラウザは要らない。
import { createRequire } from 'node:module'
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { dirname, extname, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT || 'playwright')
const [font, out, ...shots] = process.argv.slice(2)
if (!font || !out) { console.error('使い方: node compose.mjs <フォント.ttf> <出力先> [画面 5 枚まで]'); process.exit(1) }
const data = (path, type) => `data:${type};base64,${readFileSync(path).toString('base64')}`
const type = { '.png': 'image/png', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg' }
const config = {
  shots: shots.map(p => (p === '-' ? null : data(p, type[extname(p).toLowerCase()]))),
  card: (process.env.CARD || '0.05,0.23,0.95,0.731').split(',').map(Number),
}
const html = readFileSync(resolve(dirname(fileURLToPath(import.meta.url)), 'compose.html'), 'utf8')
  .replace('FONT_URL', data(font, 'font/ttf')).replace('<script>', () => `<script>window.CONFIG=${JSON.stringify(config)}</script><script>`)
mkdirSync(out, { recursive: true })
const browser = await chromium.launch(process.env.CHROME ? { executablePath: process.env.CHROME } : {})
const page = await browser.newPage({ viewport: { width: 4824, height: 2622 } })
page.on('pageerror', e => { console.error(e); process.exit(1) })
await page.setContent(html)
await page.waitForFunction('window.READY')
for (let i = 0; i < 4; i++) await page.screenshot({ path: resolve(out, `${i + 1}.png`), clip: { x: i * 1206, y: 0, width: 1206, height: 2622 } })
const strip = [1, 2, 3, 4].map(i => `<img src="${data(resolve(out, `${i}.png`), 'image/png')}" width="540">`).join('')
await page.setViewportSize({ width: 2250, height: 1204 })
await page.setContent(`<body style="margin:15px;display:flex;gap:20px;background:#fff">${strip}`)
await page.waitForFunction('[...document.images].every(i => i.complete)')
await page.screenshot({ path: resolve(out, 'overview.png') })
await browser.close()
console.log(`できた: ${out}`)
