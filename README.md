# RoomPaint（仮名）

iPhone 1 台・1 人で遊ぶ AR ゲームです。60 秒間、自分の部屋の床と壁にインクを撃って塗り、塗った面積（m²）を競います。

- 設計: `.kiro/specs/room-paint/design.md`
- 実装計画: `.kiro/specs/room-paint/tasks.md`
- 旧構想（2 台で対戦・2025 年）のコード: タグ `archive/ar-splatoon-game-v0`

## 必要なもの
- Xcode 26.6 以降、XcodeGen（`brew install xcodegen`）
- 遊ぶには ARKit に対応した iPhone（iOS 18 以降）

## 使い方
```bash
make generate     # Xcode プロジェクトを作る
make test-core    # ロジックのテスト（Mac）
make sim-smoke    # Simulator で起動確認
make device-install
```

## ライセンス
MIT（`LICENSE`）
