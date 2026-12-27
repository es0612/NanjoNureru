# Technology Stack

- Swift（言語モードは 5）・SwiftUI・RealityKit（`ARView`）・ARKit（平面検出のみ）
- 最低 iOS 18.0、iPhone のみ・縦向きのみ。Xcode 26.6 で開発
- XcodeGen（`project.yml`）。`.xcodeproj` は生成物で git に入れない
- ロジックはローカル SPM パッケージ `Packages/PaintCore`（AR に依存しない）。Mac の `swift test` で Swift Testing を走らせる
- 外部ライブラリなし、ネットワーク通信なし。保存は `UserDefaults`（自己ベスト・遊んだ回数・遊んだ回の記録〔最大 50 回〕だけ）

## コマンド
```bash
make generate     # project.yml から RoomPaint.xcodeproj を作る
make test-core    # PaintCore のテスト（Mac）
make test-app     # アプリのテスト（このリポ専用の Simulator「RoomPaint Smoke」）
make build        # 実機向けビルド（端末は不要）
make sim-smoke    # 専用の Simulator で起動して 10 秒生きているか。autoFire の起動でゲーム画面まで進むかも見る（実機に渡す前に毎回）
make sim-ui       # Simulator で画面を押して確かめる（共有の「画像を保存」を 2 回・安全の一言・ポリシーのリンクを 2 回・ボタンの文言。3〜4 分）
make check-pages  # 公開するページ（docs/）に空き（【連絡先】など）が残っていたり、公開中の枝（origin/gh-pages）と中身が違っていたら止まる
make device-install                  # ペアリング済みの iPhone に入れる
make device-log                      # ロック解除を待って起動し、build/device.log にログを残す（裏で走らせる）
make device-log ARGS="autoFire"      # 置きっぱなしの自動連射で 3 周（Debug のみ。タイトルを飛ばしてゲーム画面から始まる）
make device-log ARGS="noSplatsAfterFirstLap"  # 手で遊ぶ。2 周目からは見た目のしぶきを置かない（Debug のみ。メモリの原因を分けるため）
make device-log ARGS="wallProbe"     # 立てかけるだけ。カメラの前に作りものの壁を置き、20 秒ごとに 1 つだけ変える（Debug のみ。約 3 分 40 秒で自分で閉じる）
make probe-log                       # ↑ のログを読み、どの段（枚数・距離・倍率・撮影）で重くなったかを出す
make device-log ARGS="memDetail"     # 手で遊ぶ。1 秒ごとに、メモリの内訳（Metal の確保・種類ごとの量）と AR の状態を [RPM] の行に残す（Debug のみ）
make mem-log                         # ↑ のログを読み、増えた分が何のメモリかを出す
make device-install PROBE=1          # 計測つきのビルドを入れる（Debug のみ）。ホーム画面から開いて 2 周遊ぶ。1 周目はふつう、2 周目は 1 周目のしぶきを 5 秒ごとに描き方を変えて出し直す
make draw-log LOG=<ログ>             # ↑ のログ（make device-pull で取り出す）を読み、メモリが戻らない描き方を出す
make test-scripts                    # ログを読むスクリプトのテストを全部
make device-pull                     # 端末の中に残したログ（Debug のみ・新しい 10 本）を build/rp-logs/ に取り出す
make judge-log FLAGS=--stationary    # ログを設計 §7 の物差しで判定（手で遊んだ回は FLAGS なし。LOG= で別のファイル）
                                     # 置きっぱなしの判定は 2・3 周目で読む（1 周目は、立てかける途中の動きが入る）
make replay-hits LOG=<ログ>          # 実機の着弾の記録（[RPH] の行・Debug のみ）を、今の数え方で Mac で数え直す
```

## 実機で分かったこと（試作 2026-12-06）
- しぶきのメッシュとマテリアルは起動時に 1 回作って使い回す
- LiDAR メッシュ（シーン再構成＋遮蔽＋当たり判定）は約 400 発で 15〜17fps に落ち、強制終了した。平面のみは 592 発で 60fps 前後
- AR は Simulator で動かない。Simulator では起動と画面までを確かめ、手触りは実機で確かめる
- ARKit の録画再生（Xcode のスキーム）は、AppleScript で `run` すると Xcode が落ちて使えなかった（`.kiro/specs/room-paint/replay-spike.md`）
