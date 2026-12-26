# Project Structure

```
project.yml                     XcodeGen の設定
Makefile                        よく使うコマンド
scripts/sim-smoke.sh            Simulator の起動確認
App/                            アプリ本体（SwiftUI）
  RoomPaintApp.swift            入口。AR 非対応なら UnsupportedView（合図 forceGame で Simulator でもゲーム画面へ）
  GameModel.swift               画面と AR をつなぐ状態（@Observable）
  AR/                           ARView・当たり判定・しぶきの配置
  Views/                        タイトル・スキャン・プレイ・結果などの画面
  Share/  Audio/  Resources/
AppTests/                       アプリのテスト（Swift Testing・Simulator）
Packages/PaintCore/             AR に依存しないロジック（Round・PaintedArea・BestScoreStore）とテスト
.kiro/specs/room-paint/         設計書・実装計画・確認の記録
```

## 方針
- 層を増やさない。旧構想の 4 層構造（Domain / Application / Infrastructure / Presentation）は使わない
- テストできるロジックは PaintCore に寄せ、AR の部分は薄く保つ
- 1 ファイル 1 つの役割。ファイルが大きくなったら分ける
