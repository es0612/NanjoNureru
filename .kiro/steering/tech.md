# Technology Stack

- Swift（言語モードは 5）・SwiftUI・RealityKit（`ARView`）・ARKit（平面検出のみ）
- 最低 iOS 18.0、iPhone のみ・縦向きのみ。Xcode 26.6 で開発
- XcodeGen（`project.yml`）。`.xcodeproj` は生成物で git に入れない
- ロジックはローカル SPM パッケージ `Packages/PaintCore`（AR に依存しない）。Mac の `swift test` で Swift Testing を走らせる
- 外部ライブラリなし、ネットワーク通信なし。保存は `UserDefaults`（自己ベストと遊んだ回数だけ）

## コマンド
```bash
make generate     # project.yml から RoomPaint.xcodeproj を作る
make test-core    # PaintCore のテスト（Mac）
make build        # 実機向けビルド（端末は不要）
make sim-smoke    # Simulator で起動して 10 秒生きているか（実機に渡す前に毎回）
make device-install                  # ペアリング済みの iPhone に入れる
make device-log ARGS="planeOnly"     # ロック解除を待って起動し、build/device.log にログを残す（裏で走らせる）
```

## 実機で分かったこと（試作 2026-12-06）
- しぶきのメッシュとマテリアルは起動時に 1 回作って使い回す
- LiDAR メッシュ（シーン再構成＋遮蔽＋当たり判定）は約 400 発で 15〜17fps に落ち、強制終了した。平面のみは 592 発で 60fps 前後
- AR は Simulator で動かない。Simulator では起動と画面までを確かめ、手触りは実機で確かめる
- ARKit の録画再生（Xcode のスキーム）は、AppleScript で `run` すると Xcode が落ちて使えなかった（`.kiro/specs/room-paint/replay-spike.md`）
