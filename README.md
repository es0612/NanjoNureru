<h1><a href="https://apps.apple.com/jp/app/id6852934495"><!-- 絵:hero --><picture><source media="(min-width: 481px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-narrow-dark.svg"><img src="docs/readme/hero-narrow-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-compact-dark.svg"><img src="docs/readme/hero-compact-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-mid-dark.svg"><img src="docs/readme/hero-mid-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 1265px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-dark.svg"><img src="docs/readme/hero-light.svg" align="absbottom" alt="なん畳ぬれる？ ペンキが落ちるたびに畳がぬれて、0.0 から 3.4 畳ぶんまで増える"></picture><!-- /絵 --></a></h1>

**なん畳ぬれる？**: iPhone 1 台・1 人で遊ぶ AR ゲームです。60 秒間、自分の部屋の床と壁にペンキをぬり、ぬった広さ（m² と畳の数）を競います。

<p><a href="https://apps.apple.com/jp/app/id6852934495"><!-- 絵:store --><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/store-dark.svg"><img src="docs/readme/store-light.svg" align="absbottom" alt="App Store でなん畳ぬれる？を見る"></picture><!-- /絵 --></a></p>

App Store: [なん畳ぬれる？](https://apps.apple.com/jp/app/id6852934495)（無料。広告とアプリ内課金はありません。iPhone、iOS 18 以上）

[あそびかた](#play) ／ [スコア](#score) ／ [開発メモ](#dev)

<h2><a id="play"></a><!-- 絵:h-play --><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/h-play-dark.svg"><img src="docs/readme/h-play-light.svg" align="absbottom" alt="あそびかた"></picture><!-- /絵 --></h2>

<p><!-- 絵:play --><picture><source media="(min-width: 481px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/play-narrow-dark.svg"><img src="docs/readme/play-narrow-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 480px), (min-width: 668px) and (max-width: 767px), (min-width: 932px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/play-compact-dark.svg"><img src="docs/readme/play-compact-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 667px), (min-width: 768px) and (max-width: 931px), (min-width: 1266px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/play-mid-dark.svg"><img src="docs/readme/play-mid-light.svg" width="100%" align="absbottom" alt=""></picture><picture><source media="(max-width: 1265px)" srcset="docs/readme/hide.svg" width="0" height="0"><source media="(prefers-color-scheme: dark)" srcset="docs/readme/play-dark.svg"><img src="docs/readme/play-light.svg" align="absbottom" alt="1. うつす: カメラで、床や壁をゆっくり映す。2. ぬる: 60 秒。押しているあいだペンキが飛ぶ。3. 畳で出る: ぬれた広さが、畳の数になる"></picture><!-- /絵 --></p>

<h2><a id="score"></a><!-- 絵:h-score --><picture><source media="(prefers-color-scheme: dark)" srcset="docs/readme/h-score-dark.svg"><img src="docs/readme/h-score-light.svg" align="absbottom" alt="スコアは、畳の数"></picture><!-- /絵 --></h2>

60 秒が終わると、ぬれた広さが m² と畳の数で出ます。1 畳は 1.62 m² で数えます。

カメラの映像は、床と壁の位置を知るために使うだけで、iPhone の外には送りません。

- サポート: https://es0612.github.io/NanjoNureru/
- プライバシーポリシー: https://es0612.github.io/NanjoNureru/privacy-policy.html

<h2><a id="dev"></a>開発メモ</h2>

開発中の名前は RoomPaint で、プロジェクトやコマンドにはこの名前が残っています。

- 設計: `.kiro/specs/room-paint/design.md`
- 実装計画: `.kiro/specs/room-paint/tasks.md`
- App Store に出す準備: `.kiro/specs/store-release-prep/`
- 旧構想（2 台で対戦・2025 年）のコード: `main` の `353385c` まで（この版を入れる前の最後のコミット）

### 必要なもの
- Xcode 26.6 以降、XcodeGen（`brew install xcodegen`）
- 遊ぶには ARKit に対応した iPhone（iOS 18 以降）

### コマンド
```bash
make generate     # Xcode プロジェクトを作る
make test-core    # ロジックのテスト（Mac）
make sim-smoke    # Simulator で起動確認
make device-install
```

### この README の絵

絵は `docs/readme/gen/gen.mjs` が作ります。SVG は手で直さず、文や数字は `gen.mjs` の `DATA` を直して流します（`docs/readme/` の SVG と、この README の絵のタグが入れ替わります）。部屋の中が写る写真や画面の画像は使わず、図形だけで描いています。

```bash
npm i --no-save opentype.js @expo-google-fonts/m-plus-rounded-1c && node docs/readme/gen/gen.mjs
```

### ライセンス
MIT（`LICENSE`）
