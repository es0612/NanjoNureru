# 部屋塗りゲーム v1.0 実装計画

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** iPhone 1 台・1 人で、60 秒間に現実の床と壁へインクを撃って塗り、塗った m² を競える。結果の部屋を撮って共有できる、遊べる版を作る。

**Architecture:** SwiftUI のアプリ本体と、AR に依存しないロジックの SPM パッケージ `PaintCore` の 2 つに分ける。`PaintCore` は Mac の `swift test` で TDD し、AR の部分（RealityKit `ARView`＋ARKit の平面検出）は薄く保って、Simulator の起動確認と実機ログで確かめる。

**Tech Stack:** Swift 5 言語モード・SwiftUI・RealityKit（`ARView`）・ARKit（平面検出のみ）・Swift Testing・XcodeGen・Xcode 26.6

**Spec:** `.kiro/specs/room-paint/design.md`（承認済み 2026-12-06）

**Branch:** `spike/room-paint` の先頭（設計書のコミット）から `feature/room-paint-v1` を切って作業する。main へのマージと push は、終わってからオーナーに聞く。

## Global Constraints

- 最低 iOS 18.0。iPhone のみ（`TARGETED_DEVICE_FAMILY: "1"`）、縦向きのみ。
- `DEVELOPMENT_TEAM: UUD4WPFJTD`、`CODE_SIGN_STYLE: Automatic`。開発用 Bundle ID は `com.asapapalab.RoomPaint`（仮。`com.arsplatoon.game` は使わない）。TestFlight・App Store には出さない。
- 外部ライブラリなし。ネットワーク通信なし。カメラ映像を端末の外に出さない。共有は利用者の操作でだけ行う。
- 文言は日本語のみ。String Catalog（`Localizable.xcstrings`、sourceLanguage `ja`）に置く。
- 名前・見た目・文言・音はオリジナル。既存の有名ゲームの名前・キャラクター・用語（「スプラ」「イカ」「ナワバリ」など）を使わない。表示名は仮に「RoomPaint」。
- ゲームの数値: 1 ラウンド 60 秒／長押しで 1 秒に 12 発／照準のまわりに ±22pt 散らす／しぶきの大きさ 0.12〜0.24m／面積のマス 0.05m／しぶき 1 発で塗った扱いにする円の半径＝大きさ×0.4。
- しぶきのメッシュとマテリアルは起動時に 1 回だけ作り、使い回す（試作で 1 発ごとに作るとメモリが増えた）。
- 平面検出は `[.horizontal, .vertical]`。`sceneReconstruction`（LiDAR メッシュ）は使わない。
- 実機に渡す前に、毎回 `make sim-smoke` を通す（設計 §7 #1）。
- 「完了」は、そのタスクの確認コマンドの結果を読んでから書く。実機で通していないものは validating と書く。

## Review Focus

1. **ラウンド中にトラッキングを見失う／アプリが裏に回る** → 一時停止し、残り時間は減らない。戻ったら残り時間から再開する。テスト: Task 2 `pauseStopsClockAndResumeContinuesToFinish`。
2. **戻ったら平面が消えていた** → スキャンに戻るが、残り時間は保つ。スタートで残り時間から再開する。テスト: Task 2 `surfacesLostWhilePausedReturnsToScanningKeepingRemaining`。
3. **フレームが大きく飛ぶ（1 回の dt が残り時間より長い）** → 残り時間は 0 で止まり、マイナスにならずに「終了」になる。テスト: Task 2 `largeStepClampsToZeroAndFinishes`。
4. **タイムアップ後や一時停止中に着弾した弾** → 面積にもしぶき数にも数えない。テスト: Task 2 `acceptsHitsOnlyWhilePlaying`、Task 5 で `GameModel.registerHit` がこれを見る（テスト `hitsAfterFinishAreIgnored`）。
5. **斜め向きの壁（ARKit のワールド軸に対して 45° 回った壁）と、小さなしぶきの重なり** → 床と同じ精度で数えられる（試作の 3D マスの数え方では、45° の壁で本当の約 55% になると 2026-12-06 に計算で確かめた）。テスト: Task 3 `diagonalWallDiscMatchesCircleArea`・`manySmallSplatsOnRotatedWallMatchUnionArea`。

---

## ファイル構成

```
project.yml                     XcodeGen（新規・旧を置き換え）
Makefile                        generate / test-core / build / sim-smoke / device-install / device-log
scripts/sim-smoke.sh            Simulator で起動して 10 秒生きているか
scripts/make_sounds.py          効果音の WAV を合成して書き出す（素材のライセンス問題を避ける）
App/
  RoomPaintApp.swift            @main
  GameModel.swift               @Observable。Round・PaintedArea・BestScoreStore を持ち、画面と AR をつなぐ
  AR/PaintARController.swift    ARView・セッション・当たり判定・連射・しぶきの配置・スナップショット
  AR/SplatResources.swift       共有のメッシュ・マテリアル・しぶき模様
  Views/GameView.swift          AR の上に、フェーズごとの画面を重ねる
  Views/TitleView.swift / ScanOverlay.swift / HUDView.swift / ResultView.swift / UnsupportedView.swift
  Share/ShareImage.swift        スナップショットにスコアと表示名を重ねる
  Audio/SoundPlayer.swift       効果音と触覚
  Resources/Assets.xcassets, Localizable.xcstrings, Sounds/*.wav
AppTests/
  GameModelTests.swift          GameModel の結線（Swift Testing・Simulator）
Packages/PaintCore/
  Package.swift
  Sources/PaintCore/Round.swift, PaintedArea.swift, BestScoreStore.swift
  Tests/PaintCoreTests/RoundTests.swift, PaintedAreaTests.swift, BestScoreStoreTests.swift
```

参照する試作: `Spike/RoomPaint/Sources/`（コミットしていない。worktree で作業するときは `/Users/shinya/workspace/claude/AR_spla/Spike/RoomPaint/Sources/` を絶対パスで読む）。

---

### Task 0: ARKit の録画を再生して、人が歩かずに測れるか（大胆案・60 分の時間枠）

**Files:**
- Create: `.kiro/specs/room-paint/replay-spike.md`（結果の記録）

**Interfaces:**
- Produces: 「go」なら、Task 5・6 の実機確認を録画の再生で回す手順。「no-go」なら、今までどおりオーナーが歩いて遊ぶ。

- [ ] **Step 1: 一次情報で確かめる**: Apple の公式ドキュメントと Xcode のヘルプで、(a) ARKit のセッションを録画する方法（Reality Composer の「AR セッションを記録」が今も使えるか）、(b) Xcode のスキームの「ARKit Replay data」の設定、(c) その設定が `xcodebuild` / `devicectl` からの起動でも効くか、を確かめる。分からないものは「未確認」と書く。
- [ ] **Step 1b: 試作に起動の合図 `autoFire` を足す**（平面が見つかったら 60 秒撃ち続ける。再生中は誰もボタンを押さないため）。`planeOnly` と一緒に渡す。合図は「-」で始めない。
- [ ] **Step 2: オーナーに 1 回だけ録画を頼む**（できる見込みが立ったときだけ）。リビングを 60 秒映す。
- [ ] **Step 3: 試作アプリ（`Spike/RoomPaint`）を録画の再生で 2 回起動し**、`[SPIKE]` のログを Mac で受ける（`~/.claude/skills/ios-device-check/console-capture.sh`）。
- [ ] **Step 4: 判定**: go＝Claude の操作だけで 2 回再生でき、2 回とも `splats` が 500 発以上まで増え、平均 fps の差が ±10% 以内。go なら `autoFire` を Task 5 の Debug ビルドにも入れる。どれかが満たせなければ no-go。60 分を超えたら no-go。
- [ ] **Step 5: 結果を `replay-spike.md` に書いてコミット**（事実・未確認・判定を分ける）。

```bash
git add .kiro/specs/room-paint/replay-spike.md
git commit -m "docs: ARKit 録画再生の検証結果"
```

---

### Task 1: 旧コードを退避して、新しい土台を作る

**Files:**
- Delete（git rm）: `Sources/` `Packages/`（旧の 4 パッケージ） `Tests/` `Resources/` `.kiro/specs/ar-splatoon-game/` 旧 `project.yml` 旧 `Makefile`
- Create: `project.yml` `Makefile` `scripts/sim-smoke.sh` `App/RoomPaintApp.swift` `App/Views/GameView.swift`（仮の中身） `App/Views/UnsupportedView.swift` `App/Resources/Assets.xcassets` `App/Resources/Localizable.xcstrings` `Packages/PaintCore/Package.swift` `Packages/PaintCore/Sources/PaintCore/PaintCore.swift`（空の名前空間）
- Modify: `README.md` `.kiro/steering/product.md` `.kiro/steering/tech.md` `.kiro/steering/structure.md`（設計に合わせて書き直す。旧構想の文言を残さない）

**Interfaces:**
- Produces: `make generate` / `make build` / `make sim-smoke` が動く土台（`make test-core` は Task 2 で最初のテストが入ってから使う）。ターゲット名 `RoomPaint`、スキーム `RoomPaint`、プロジェクト `RoomPaint.xcodeproj`（Makefile の xcodebuild には必ず `-project RoomPaint.xcodeproj` を付ける）。テストターゲットは、`PaintCore` のものを Task 2、`AppTests` を Task 5 で足す（空のフォルダは git に残らず、SwiftPM と XcodeGen も困るため）。`PaintCore` は `platforms: [.iOS(.v18), .macOS(.v14)]`（Mac で `swift test` するため）。

- [ ] **Step 1: 旧コードにタグを付ける**: `git tag archive/ar-splatoon-game-v0 353385c`（main の最後のコミット）。push はしない。
- [ ] **Step 2: 旧コードを `git rm -r` で外す**（タグから戻せる）。git の管理外で残っている旧 `ARSplatoonGame.xcodeproj`（XcodeGen の生成物）は `rm -rf` で消す。`LICENSE` `.swiftlint.yml` `.swiftformat` `.gitignore` `CLAUDE.md` `.claude/` `.kiro/steering/` は残す。
- [ ] **Step 3: `project.yml` を書く**: `Spike/RoomPaint/project.yml` を元に、Global Constraints の値で `RoomPaint`（application）と、ローカルパッケージ `PaintCore` の依存を定義する。`INFOPLIST_KEY_NSCameraUsageDescription: "部屋を塗るためにカメラを使います"`、`INFOPLIST_KEY_CFBundleDisplayName: "RoomPaint"`。
- [ ] **Step 4: 起動すると、AR 非対応（Simulator を含む）なら `UnsupportedView` を、対応なら仮の `GameView` を出す**（判定は `ARWorldTrackingConfiguration.isSupported`）。ただし起動の合図 `forceGame` があれば、Simulator でも `GameView` を出す（AR の中身は動かないが、画面と資源の作成までは起動確認できる。試作で確かめ済み）。`UnsupportedView` の文言: 「この端末では遊べません」「カメラで部屋を認識できる iPhone が必要です」。
- [ ] **Step 5: `scripts/sim-smoke.sh` と `Makefile` を書く**: `sim-smoke` は、空いている iPhone の Simulator にビルドして入れ、合図なしと `forceGame` の 2 回それぞれで起動して 10 秒待ち、`xcrun simctl spawn <id> launchctl list | grep com.asapapalab.RoomPaint` が見つかれば `SMOKE OK`（2 回とも）で終了コード 0、見つからなければ 1。`device-install` は `xcrun devicectl device install app`、`device-log` は `console-capture.sh` を呼ぶ。
- [ ] **Step 6: 確認**

Run: `make generate && make build && make sim-smoke`
Expected: `** BUILD SUCCEEDED **` の後に `SMOKE OK`。

- [ ] **Step 7: README と steering を書き直す**（何を作るか・作らないか・コマンド・フォルダ構成。旧構想の「対戦」「Multipeer」「SwiftData」などの記述を消す）。
- [ ] **Step 8: Commit**（パスを指定して stage。`Spike/` は入れない）

```bash
# 旧コードの削除は Step 2 の git rm で stage 済み
git add project.yml Makefile App scripts Packages/PaintCore README.md .kiro/steering
git commit -m "chore: 旧コードを退避し、部屋塗りゲームの土台を作る"
git show --stat HEAD | tail -5
```

---

### Task 2: ラウンドの状態と 60 秒のタイマー（`Round`）

**Files:**
- Create: `Packages/PaintCore/Sources/PaintCore/Round.swift`
- Modify: `Packages/PaintCore/Package.swift`（テストターゲット `PaintCoreTests` を足す）
- Test: `Packages/PaintCore/Tests/PaintCoreTests/RoundTests.swift`

**Interfaces:**
- Produces:
```swift
public enum RoundPhase: Equatable, Sendable { case scanning, ready, playing, paused, finished }
public struct Round: Equatable, Sendable {
    public static let duration: TimeInterval = 60
    public private(set) var phase: RoundPhase       // 初期値 .scanning
    public private(set) var remaining: TimeInterval // 初期値 60
    public var acceptsHits: Bool                     // phase == .playing のときだけ true
    public init()
    public mutating func surfaceFound()   // scanning → ready（他のフェーズでは何もしない）
    public mutating func surfacesLost()   // ready・paused → scanning（remaining は保つ）
    public mutating func start()          // ready → playing（remaining から）
    public mutating func pause()          // playing → paused
    public mutating func resume()         // paused → playing
    public mutating func advance(by dt: TimeInterval) // playing のときだけ減らす。0 で止めて finished
    public mutating func restart()        // finished → ready、remaining = 60
}
```

- [ ] **Step 1: 失敗するテストを書く**（時計は最後まで進める）

```swift
@Test func startsScanningWithFullTime() { let r = Round(); #expect(r.phase == .scanning); #expect(r.remaining == 60) }
@Test func startIsIgnoredWhileScanning() { var r = Round(); r.start(); #expect(r.phase == .scanning) }
@Test func runsToFinishInSmallSteps() {
    var r = Round(); r.surfaceFound(); r.start()
    for _ in 0..<(60 * 60) { r.advance(by: 1.0 / 60) }
    #expect(r.phase == .finished); #expect(r.remaining == 0)
}
@Test func largeStepClampsToZeroAndFinishes() {
    var r = Round(); r.surfaceFound(); r.start(); r.advance(by: 75)
    #expect(r.remaining == 0); #expect(r.phase == .finished)
}
@Test func pauseStopsClockAndResumeContinuesToFinish() {
    var r = Round(); r.surfaceFound(); r.start(); r.advance(by: 10)
    r.pause(); r.advance(by: 30); #expect(r.remaining == 50); #expect(r.phase == .paused)
    r.resume(); r.advance(by: 49.5); #expect(r.phase == .playing)
    r.advance(by: 0.5); #expect(r.phase == .finished); #expect(r.remaining == 0)
}
@Test func surfacesLostWhilePausedReturnsToScanningKeepingRemaining() {
    var r = Round(); r.surfaceFound(); r.start(); r.advance(by: 10); r.pause(); r.surfacesLost()
    #expect(r.phase == .scanning); #expect(r.remaining == 50)
    r.surfaceFound(); r.start(); #expect(r.phase == .playing); r.advance(by: 50); #expect(r.phase == .finished)
}
@Test func acceptsHitsOnlyWhilePlaying() {
    var r = Round(); #expect(!r.acceptsHits); r.surfaceFound(); #expect(!r.acceptsHits)
    r.start(); #expect(r.acceptsHits); r.pause(); #expect(!r.acceptsHits)
    r.resume(); r.advance(by: 60); #expect(!r.acceptsHits)
}
@Test func restartGivesASecondFullRoundToFinish() {
    var r = Round(); r.surfaceFound(); r.start(); r.advance(by: 60); r.restart()
    #expect(r.phase == .ready); #expect(r.remaining == 60)
    r.start(); r.advance(by: 60); #expect(r.phase == .finished)   // 2 周目も終わりまで
}
```

- [ ] **Step 2: 失敗を確かめる**: `make test-core` → `Round` が無くてビルドに失敗する。
- [ ] **Step 3: `Round` を実装する**（上の Interfaces のとおり）。1/60 を 3,600 回引くと約 2e-12 秒が残る（2026-12-06 に計算で確かめた）ので、`remaining = max(0, remaining - dt)` の後、`remaining < 1e-6` なら `remaining = 0` にして終了にする。
- [ ] **Step 4: 通るのを確かめる**: `make test-core` → 8 件 PASS。
- [ ] **Step 5: Commit**

```bash
git add Packages/PaintCore/Package.swift Packages/PaintCore/Sources/PaintCore/Round.swift Packages/PaintCore/Tests/PaintCoreTests/RoundTests.swift
git commit -m "feat: ラウンドの状態と60秒タイマーを追加"
```

---

### Task 3: 塗った面積（`PaintedArea`）

**Files:**
- Create: `Packages/PaintCore/Sources/PaintCore/PaintedArea.swift`
- Test: `Packages/PaintCore/Tests/PaintCoreTests/PaintedAreaTests.swift`

**Interfaces:**
- Produces:
```swift
public struct PaintedArea: Sendable {
    public static let cellSize: Float = 0.05
    public init()
    public var squareMeters: Float { get }
    public mutating func paintDisc(center: SIMD3<Float>, normal: SIMD3<Float>, radius: Float)
    public mutating func reset()
}
```

- [ ] **Step 1: 失敗するテストを書く**

```swift
@Test func floorDiscMatchesCircleArea() {
    var a = PaintedArea(); a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.5)
    #expect(abs(a.squareMeters - .pi * 0.25) / (.pi * 0.25) < 0.10)
}
@Test func diagonalWallDiscMatchesCircleArea() {
    var a = PaintedArea(); let n = simd_normalize(SIMD3<Float>(1, 0, 1))
    a.paintDisc(center: [0.3, 1.2, -0.7], normal: n, radius: 0.5)
    #expect(abs(a.squareMeters - .pi * 0.25) / (.pi * 0.25) < 0.10)
}
@Test func paintingSameDiscTwiceDoesNotCountTwice() {
    var a = PaintedArea(); a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
    let once = a.squareMeters; a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
    #expect(a.squareMeters == once)
}
@Test func twoSeparateDiscsAddUp() {
    var a = PaintedArea(); a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3)
    let one = a.squareMeters; a.paintDisc(center: [2, 0, 0], normal: [0, 1, 0], radius: 0.3)
    #expect(abs(a.squareMeters - one * 2) / (one * 2) < 0.05)
}
@Test func manySmallSplatsOnRotatedWallMatchUnionArea() {
    // 0.6rad 回った壁に、半径 0.048〜0.096m のしぶきを 300 個（固定シードの乱数で）置く。
    // 本当の面積は、壁の面の上を 5mm 間隔でたどって「どれかの円に入る点」を数えて求める（テストの中の補助関数）。
    // 期待: |squareMeters / 本当の面積 - 1| < 0.10
}
@Test func resetClearsArea() {
    var a = PaintedArea(); a.paintDisc(center: [0, 0, 0], normal: [0, 1, 0], radius: 0.3); a.reset()
    #expect(a.squareMeters == 0)
}
```

- [ ] **Step 2: 失敗を確かめる**: `make test-core` → `PaintedArea` が無くて失敗。
- [ ] **Step 3: 実装する**（2026-12-06 に試しコードで、床・45° の壁・30° の壁・小さなしぶき 300 個の重なりのどれも誤差 3% 以内を確かめた方式。試作の 3D マスの方式は 45° の壁で約 55% になるので使わない）:

```text
法線 n を正規化し、成分の絶対値が一番大きい軸 dom を選ぶ。残りの 2 軸を (i, j) とする。
面の鍵 = (n を 20 倍して丸めた 3 つの整数, n·center を cellSize で割って丸めた整数)
円を (i, j) 平面に写した外接範囲（中心 ± (radius / |n[dom]| + cellSize)）の 2D マス (a, b) について:
  マスの中心 (i, j) = ((a + 0.5)·cellSize, (b + 0.5)·cellSize)、dom の座標は面の式 n·p = n·center から求める
  その点 p が center から radius 以内なら、鍵 (面の鍵, a, b) に重み 1 / |n[dom]| を入れる（同じ鍵は上書き）
面積 = 重みの合計 × cellSize²
```

- [ ] **Step 4: 通るのを確かめる**: `make test-core` → 6 件 PASS（Task 2 と合わせて 14 件）。
- [ ] **Step 5: Commit**

```bash
git add Packages/PaintCore/Sources/PaintCore/PaintedArea.swift Packages/PaintCore/Tests/PaintCoreTests/PaintedAreaTests.swift
git commit -m "feat: 塗った面積をマスで数える"
```

---

### Task 4: 自己ベスト（`BestScoreStore`）

**Files:**
- Create: `Packages/PaintCore/Sources/PaintCore/BestScoreStore.swift`
- Test: `Packages/PaintCore/Tests/PaintCoreTests/BestScoreStoreTests.swift`

**Interfaces:**
- Produces:
```swift
public final class BestScoreStore {
    public init(defaults: UserDefaults = .standard)
    public var best: Float { get }        // キー "bestArea"、初期値 0
    public var playCount: Int { get }     // キー "playCount"、初期値 0
    @discardableResult public func record(_ area: Float) -> Bool // playCount を 1 増やし、best を厳密に上回れば更新して true
}
```

- [ ] **Step 1: 失敗するテストを書く**（各テストは `UserDefaults(suiteName: "test-\(UUID())")!` を使い、最後に `removePersistentDomain`）

```swift
@Test func firstRecordBecomesBest() { let s = makeStore(); #expect(s.record(1.5)); #expect(s.best == 1.5); #expect(s.playCount == 1) }
@Test func lowerOrEqualDoesNotReplaceBest() { let s = makeStore(); s.record(2); #expect(!s.record(2)); #expect(!s.record(1)); #expect(s.best == 2); #expect(s.playCount == 3) }
@Test func zeroAreaIsNotANewBest() { let s = makeStore(); #expect(!s.record(0)); #expect(s.best == 0) }
@Test func survivesNewInstance() { let d = makeDefaults(); BestScoreStore(defaults: d).record(3); #expect(BestScoreStore(defaults: d).best == 3) }
```

- [ ] **Step 2: 失敗を確かめる**: `make test-core` → 失敗。
- [ ] **Step 3: 実装する**。
- [ ] **Step 4: 通るのを確かめる**: `make test-core` → 計 18 件 PASS。
- [ ] **Step 5: Commit**

```bash
git add Packages/PaintCore/Sources/PaintCore/BestScoreStore.swift Packages/PaintCore/Tests/PaintCoreTests/BestScoreStoreTests.swift
git commit -m "feat: 自己ベストと遊んだ回数を保存する"
```

---

### Task 5: AR で撃って塗る芯（`GameModel` と `PaintARController`）

**Files:**
- Create: `App/GameModel.swift` `App/AR/PaintARController.swift` `App/AR/SplatResources.swift`
- Modify: `App/Views/GameView.swift`（AR 画面と照準・長押しボタン・残り時間と m² の仮表示） `project.yml`（`AppTests`: bundle.unit-test・Swift Testing・ホストは `RoomPaint`）
- Test: `AppTests/GameModelTests.swift`

**Interfaces:**
- Consumes: `Round`、`PaintedArea`、`BestScoreStore`（Task 2〜4）
- Produces:
```swift
@Observable final class GameModel {
    init(store: BestScoreStore = BestScoreStore())
    let store: BestScoreStore
    private(set) var round: Round
    private(set) var area: PaintedArea
    private(set) var splatCount: Int
    var isFiring: Bool
    var lastResult: (area: Float, isNewBest: Bool)?        // finished になった瞬間に 1 回だけ store.record して入れる
    func tick(dt: TimeInterval)                             // round.advance。finished になった瞬間に lastResult を作る
    @discardableResult func registerHit(center: SIMD3<Float>, normal: SIMD3<Float>, size: Float) -> Bool
                                                            // round.acceptsHits のときだけ area.paintDisc(radius: size * 0.4)・splatCount += 1 して true
    func surfacesChanged(planeCount: Int)                   // 0 → round.surfacesLost()、1 以上 → round.surfaceFound()
    func setTrackingNormal(_ normal: Bool)                  // AR から。false → pause
    func setAppActive(_ active: Bool)                       // scenePhase から。false → pause
                                                            // 両方 true に戻り、かつ round.phase == .paused のときだけ resume
    func start()
    func restart()                                          // area.reset・splatCount = 0・lastResult = nil・round.restart() の後に round.start()（設計: もう一回はスキャンを飛ばしてプレイへ）
}
final class PaintARController: NSObject, ARSessionDelegate {
    init(model: GameModel)
    func makeView() -> ARView
    func clearSplats()
    func snapshot(_ completion: @escaping (UIImage?) -> Void)
    var aimIsOnSurface: Bool { get }                        // 照準の先に平面があるか（毎フレーム更新）
}
```

- [ ] **Step 1: 失敗するテストを書く**（`AppTests`、Simulator で走る）

```swift
@Test func hitsAfterFinishAreIgnored() {
    let m = GameModel(store: testStore()); m.surfacesChanged(planeCount: 1); m.start(); m.tick(dt: 60)
    #expect(!m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2)); #expect(m.splatCount == 0); #expect(m.area.squareMeters == 0)
}
@Test func hitsWhilePausedAreIgnored() { /* start → setTrackingNormal(false) → registerHit が false */ }
@Test func resumesOnlyWhenTrackingAndAppAreBothBack() {
    /* start → setAppActive(false) → setTrackingNormal(false) → setAppActive(true): まだ paused
       → setTrackingNormal(true): playing → tick(60) で finished（時計を最後まで） */
}
@Test func finishRecordsResultOnce() {
    let m = GameModel(store: testStore()); m.surfacesChanged(planeCount: 1); m.start()
    m.registerHit(center: .zero, normal: [0, 1, 0], size: 0.2); m.tick(dt: 60); m.tick(dt: 1)
    #expect(m.lastResult?.isNewBest == true); #expect(m.store.playCount == 1)   // 2 回 tick しても 1 回だけ記録
}
@Test func restartClearsForSecondLap() {
    /* 1 周目を終える → restart → splatCount 0・area 0・lastResult nil・round.phase == .playing・remaining 60 → 2 周目も tick(60) で finished・playCount 2 */
}
@Test func splatResourcesBuildEveryColorAndPattern() {
    /* SplatResources() を作り、色 4 × 模様 4 の 16 個のマテリアルと、メッシュ 2 つ（しぶき・弾）があること。起動時に落ちた試作のシード計算の経路を通す */
}
```

- [ ] **Step 2: 失敗を確かめる**: `xcodebuild test -scheme RoomPaint -destination 'platform=iOS Simulator,name=iPhone 17'` → `GameModel` が無くて失敗。
- [ ] **Step 3: `GameModel` を実装する**（上の Interfaces のとおり）。
- [ ] **Step 4: テストが通るのを確かめる**: 同じコマンド → 6 件 PASS（`splatResourcesBuildEveryColorAndPattern` は Step 5 の後に通る）。
- [ ] **Step 5: `SplatResources` と `PaintARController` を実装する**: 試作の `PaintController.swift`・`SplatTexture.swift` を移す。違いは次だけ。平面のみ（`sceneReconstruction` と `sceneUnderstanding` を使わない）／しぶきの資源は `SplatResources` で起動時に 1 回作る（シードの掛け算は `&*`）／着弾は `model.registerHit` が true のときだけしぶきを置く／平面アンカーの増減で `model.surfacesChanged`、トラッキングの変化で `model.setTrackingNormal`／毎フレーム、画面中央の `raycast(.existingPlaneGeometry)` で `aimIsOnSurface` を更新し、照準の色を変える／`#if DEBUG` で 1 秒に 1 行 `[RP] fps= splats= footMB=`（`phys_footprint`）を print する。
- [ ] **Step 6: Simulator で確認**: `xcodebuild test ...` → 6 件 PASS、`make sim-smoke` → `SMOKE OK`（`forceGame` で AR 画面と資源の作成まで通る）。
- [ ] **Step 7: 実機で確認（設計 §7 #2・#4・#5b）**: `make device-install`、`make device-log` を裏で走らせてオーナーにロック解除を頼む（Task 0 が go なら録画の再生で）。合格: 60 秒撃ち続けて終了まで行く／しぶき 700 発前後で fps 50 以上／2m 離れて戻ってもずれない。ログの数字を `.kiro/specs/room-paint/device-checks.md` に書く。
- [ ] **Step 8: Commit**

```bash
git add project.yml App/GameModel.swift App/AR AppTests/GameModelTests.swift App/Views/GameView.swift .kiro/specs/room-paint/device-checks.md
git commit -m "feat: 平面に撃って塗るARの芯を追加"
```

---

### Task 6: 画面の流れ（タイトル → スキャン → プレイ → 結果 → もう一回）

**Files:**
- Create: `App/Views/TitleView.swift` `App/Views/ScanOverlay.swift` `App/Views/HUDView.swift` `App/Views/ResultView.swift`
- Modify: `App/Views/GameView.swift` `App/RoomPaintApp.swift`（`scenePhase` を `model.setAppActive` に渡す）

**Interfaces:**
- Consumes: `GameModel`・`PaintARController`（Task 5）

- [ ] **Step 1: 画面を作る**: タイトル（自己ベスト「ベスト 2.35 m²」・「あそぶ」）／スキャン（`ARCoachingOverlayView`、平面が見つかって `round.phase == .ready` になったら「スタート」）／プレイ（残り秒・塗った m² を小数 2 桁）／一時停止中（「カメラを部屋に向けてください」）／結果（m²・ベスト・新記録なら「新記録！」・「もう一回」・「タイトルへ」）。もう一回は `controller.clearSplats()` と `model.restart()`（すぐプレイ中になる）を呼び、AR セッションは張り直さない。カメラを許可していないときは、`AVCaptureDevice.authorizationStatus(for: .video)` を見て説明と「設定を開く」（`UIApplication.openSettingsURLString`）を出す。
- [ ] **Step 2: Simulator で確認**: `make sim-smoke` → `SMOKE OK`（Simulator では `UnsupportedView` が出る）。
- [ ] **Step 3: 実機で確認（設計 §7 #3 と中断）**: もう一回を 3 回続け、各周の「結果画面が出て 5 秒後」の `footMB` を記録する。合格: 3 周目 ≤ 1 周目＋100MB。プレイ中にホームへ戻って 5 秒後に戻ると、残り時間が止まっていて再開する。カメラの許可を「許可しない」にして起動すると、説明と「設定を開く」が出る。結果を `device-checks.md` に足す。
- [ ] **Step 4: Commit**

```bash
git add App/Views App/RoomPaintApp.swift .kiro/specs/room-paint/device-checks.md
git commit -m "feat: タイトルから結果ともう一回までの画面の流れ"
```

---

### Task 7: 撮って共有する

**Files:**
- Create: `App/Share/ShareImage.swift`
- Modify: `App/Views/ResultView.swift`（「撮る」→ プレビュー → `ShareLink`）
- Test: `AppTests/ShareImageTests.swift`

**Interfaces:**
- Consumes: `PaintARController.snapshot`（Task 5）
- Produces: `enum ShareImage { static func compose(photo: UIImage, areaText: String, title: String) -> UIImage }`

- [ ] **Step 1: 失敗するテストを書く**: `composeKeepsPhotoSize`（500×1000 の単色画像を渡し、出力の `size` が 500×1000）、`composeDrawsBand`（出力の下端 1 割の中央の画素が、入力の単色と違う＝帯と文字が描かれている）。
- [ ] **Step 2: 失敗を確かめる**: `xcodebuild test ...` → 失敗。
- [ ] **Step 3: 実装する**: `UIGraphicsImageRenderer` で写真の下に半透明の帯を描き、「2.35 m² 塗った」と表示名「RoomPaint」を重ねる。
- [ ] **Step 4: 通るのを確かめる**。
- [ ] **Step 5: 結果画面を作る**: 結果画面の後ろでも AR を映し続け、「撮る」で `snapshot` → `compose` → プレビューと `ShareLink(item: Image, preview:)`。
- [ ] **Step 6: `make sim-smoke` → `SMOKE OK`。実機で 1 回撮って共有シートが開くことを確かめ、`device-checks.md` に足す。**
- [ ] **Step 7: Commit**

```bash
git add App/Share App/Views/ResultView.swift AppTests/ShareImageTests.swift .kiro/specs/room-paint/device-checks.md
git commit -m "feat: 塗った部屋を撮って共有する"
```

---

### Task 8: 効果音と触覚

**Files:**
- Create: `scripts/make_sounds.py` `App/Resources/Sounds/shot.wav` `App/Resources/Sounds/splat.wav` `App/Resources/Sounds/finish.wav` `App/Audio/SoundPlayer.swift`
- Modify: `App/AR/PaintARController.swift`（発射・着弾で鳴らす） `App/GameModel.swift`（終了で鳴らす）

**Interfaces:**
- Produces: `final class SoundPlayer { func play(_ sound: Sound) }`、`enum Sound { case shot, splat, finish }`

- [ ] **Step 1: `make_sounds.py` で WAV を合成する**（Python 標準の `wave` と `math` だけ。発射＝短い減衰ノイズ 60ms、着弾＝低めのポン 120ms、終了＝上がる 3 音 600ms。44.1kHz・16bit・モノラル）。素材のライセンス問題をなくすため。
- [ ] **Step 2: `SoundPlayer` を実装する**: `AVAudioPlayer` を音ごとに数個用意して回す（連射で途切れないように）。セッションは `.ambient`（消音スイッチと他アプリの音楽を尊重）。発射は 3 発に 1 回だけ鳴らす。着弾で `UIImpactFeedbackGenerator(.light)` を強さ 0.4 で鳴らす（試作と同じ）。
- [ ] **Step 3: `make sim-smoke` → `SMOKE OK`。**
- [ ] **Step 4: オーナーの耳の確認を 1 枚のチェック表にまとめて送る**（`ios-device-check` の 3 行目）: 音が鳴る／うるさすぎない／消音スイッチ ON で鳴らない。結果を `device-checks.md` に足す。
- [ ] **Step 5: Commit**

```bash
git add scripts/make_sounds.py App/Resources/Sounds App/Audio App/AR/PaintARController.swift App/GameModel.swift .kiro/specs/room-paint/device-checks.md
git commit -m "feat: 効果音と触覚を追加"
```

---

### Task 9: 仕上げの確認（面積の精度・楽しさ）と片づけ

**Files:**
- Modify: `.kiro/specs/room-paint/device-checks.md` `.kiro/specs/room-paint/design.md`（§9 未確認の更新）
- Delete: `Spike/`（コミットしていないので `rm -rf`。消す前にオーナーに確かめる）

- [ ] **Step 1: 面積の精度（設計 §7 #5）**: オーナーにテーブルの天板の縦横を測ってもらう。天板だけを塗りつぶし、結果の m² が天板の面積の ±20% に入るかを見る。
- [ ] **Step 2: 楽しさ（設計 §7 #7）**: オーナーが通しで 2 ラウンド遊び、「もう一回やりたい」かを聞く（closed 質問・推奨なし）。
- [ ] **Step 3: 設計 §7 の表のすべての行について、合否と根拠（ログの数字・テスト名・オーナーの答え）を `device-checks.md` に並べる**。通らない行があれば、直すタスクを足してから進む。
- [ ] **Step 4: `make test-core` と `xcodebuild test` と `make sim-smoke` を最後に 1 回ずつ流し、結果を読む。**
- [ ] **Step 5: 設計 §9 の未確認を更新する。試作フォルダを消すか、オーナーに closed 質問で確かめる。**
- [ ] **Step 6: Commit**

```bash
git add .kiro/specs/room-paint/device-checks.md .kiro/specs/room-paint/design.md
git commit -m "docs: v1.0 の確認結果をまとめる"
```

次の spec（名前・アイコン・プライバシーポリシー・申請・リポ名の変更）は、ここが終わってから始める。
