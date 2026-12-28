# なん畳ぬれる？

iPhone 1 台・1 人で遊ぶ AR ゲームです。60 秒間、自分の部屋の床と壁にペンキをぬり、ぬった広さ（m² と畳の数）を競います。
開発中の名前は RoomPaint で、プロジェクトやコマンドにはこの名前が残っています。

- サポート: https://es0612.github.io/NanjoNureru/
- プライバシーポリシー: https://es0612.github.io/NanjoNureru/privacy-policy.html
- 設計: `.kiro/specs/room-paint/design.md`
- 実装計画: `.kiro/specs/room-paint/tasks.md`
- App Store に出す準備: `.kiro/specs/store-release-prep/`
- 旧構想（2 台で対戦・2025 年）のコード: `main` の `353385c` まで（この版を入れる前の最後のコミット）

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
