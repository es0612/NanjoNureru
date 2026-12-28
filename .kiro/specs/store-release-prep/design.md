# Technical Design — store-release-prep

- 日付: 2026-12-13
- 状態: 承認済み（2026-12-13）
- 要件: `requirements.md`（承認済み 2026-12-13）
- 種類: 既存アプリへの小さな追加と、申請に要る設定・素材の準備（Extension）

## Overview

**Purpose**: 遊べる版の RoomPaint（仮名）を、App Store に申請を出せる状態まで運ぶ。アプリの中身に足すのは小さな 5 点（畳の表示・共有画像の帰り道・安全の一言・ポリシーのリンク・計測の欄）と、2026-12-19 に足した記録一覧（要件 13）で、残りは設定・素材・確認である。

**Users**: ストアで落とす 1 人（遊んで、見せる）と、オーナー（名前・対応機種・公開を決める）。

**Impact**: 画面の流れ（タイトル → スキャン → 60 秒 → 結果 → もう一回）は変えない。2026-12-19 に記録一覧（要件 13）を足し、タイトルから開く「きろく」の画面が 1 枚増える（流れの途中には入らない）。`PaintCore` に換算を 1 つ足し、`App/` に名前の定義とログの書き出しを足す。

### Goals
- 要件 1〜12 を満たし、オーナーが「申請を出す」を選べる状態にする
- 人にしかできない判断（名前・アイコン・対応機種・ポリシーの置き場所・公開）を、選択式の 1 回ずつにまとめる
- 実機の確認を、Mac につながずにオーナーの好きな時にできる形にする

### Non-Goals
- 対戦・LiDAR モード・広告・Game Center・英語・始まりと終わりの演出・遊び方の説明（要件 12.1。端末の中の記録一覧は 2026-12-19 から範囲内＝要件 13）
- メモリが増える原因を取り除くための描画の作り直し（原因が未確認のため。要件 8.6）
- App Store Connect への入力・ビルドのアップロード・申請・push・merge（その時にオーナーへ聞く）

## Architecture

### Existing Architecture Analysis
- `App/`（SwiftUI と AR の薄い層）と `Packages/PaintCore`（AR に依存しないロジック）の 2 つだけ。層は増やさない（`structure.md`）
- 設定は `project.yml`（XcodeGen 2.44.1）にあり、Info.plist は生成する（`GENERATE_INFOPLIST_FILE`）
- 今のビルドの Info.plist にあるのは、表示名・カメラの説明文・`arkit` の 3 つ（2026-12-13 に `build/device/` の実物で確認）
- 仮名「RoomPaint」は 5 か所に直書き（`TitleView.swift:11`、`GameView.swift:76`、`CameraDeniedView.swift:11`、`SharePreview.swift:20`、`project.yml:26`）
- 計測は Debug だけ。`PaintARController.logMetrics` が 1 秒に 1 行 `[RP]` を `print` し、Mac 側の `make device-log` が受ける
- 端末内の書類フォルダの取り出しは実績がある（12-06 に `share.png` を `xcrun devicectl device copy from … --domain-type appDataContainer` で取り出した）

### High-Level Architecture

```mermaid
graph TB
    subgraph App
        Title[TitleView]
        Scan[ScanOverlay]
        Result[ResultView]
        Share[ShareImage]
        Info[AppInfo]
        Log[MetricsLog]
        AR[PaintARController]
    end
    subgraph PaintCore
        Tatami[Tatami]
        Area[PaintedArea]
    end
    subgraph Settings
        Yml[project.yml]
        Privacy[PrivacyInfo.xcprivacy]
        Make[Makefile]
        Dev[.device 未追跡]
    end
    Title --> Info
    Share --> Info
    Result --> Tatami
    Share --> Tatami
    AR --> Log
    Yml --> Info
    Make --> Dev
```

**Architecture Integration**:
- 残すもの: 2 つの置き場所（`App/`・`PaintCore`）、起動の合図で Simulator を通す方式、`[RP]` の 1 行ログ
- 足すもの: `Tatami`（換算。テストできるので `PaintCore`）、`AppInfo`（名前とポリシーの URL の定義を 1 か所に）、`MetricsLog`（ログをファイルにも書く。Debug だけ）
- steering との食い違い: なし。`tech.md` の「ネットワーク通信なし」は保つ（ポリシーは Safari で開き、アプリ自身は通信しない）

### Key Design Decisions

**決定 1: 名前は `project.yml` の表示名を唯一の定義にする**
- **Context**: 名前が 5 か所に直書きで、決まった後に直し漏れが出る（要件 2.3）
- **Alternatives**: Swift の定数に書く／String Catalog に置く／表示名（`CFBundleDisplayName`）を読む
- **Selected Approach**: `AppInfo.displayName` が `Bundle.main` の表示名を読む。画面と共有画像はこれだけを使う
- **Rationale**: ホーム画面の名前と画面の名前が、必ず同じになる
- **Trade-offs**: テストでは表示名がテストの実行元の値になるので、`ShareImage` は今までどおり名前を引数で受ける

**決定 2: 実機ログは、起動ごとに 1 ファイルを端末内に残す**
- **Context**: 12-06 の計測は、Mac との接続・自動ロック・解除の順番で 3 回やり直した。12-07 に予定した確認は 7 日間行われなかった
- **Alternatives**: 今のまま Mac で受ける／1 つのファイルに追記する／起動ごとに新しいファイル
- **Selected Approach**: `Documents/rp-logs/rp-<起動時刻>.log` に `[RP]` の行を書く。新しい順に 10 本だけ残す。Mac 側は `make device-pull` で取り出し、今までの `make judge-log LOG=…` に渡す
- **Rationale**: 追記だと、別の起動が「次の周」と読まれてメモリの比較が狂う。起動ごとに分ければ `judge_log.py` を変えずに使える
- **Trade-offs**: 置きっぱなしの自動連射（`autoFire`）は起動の合図が要るので、今までどおり Mac から起動する

**決定 3: 対応機種は、計測の欄を足してからオーナーが選ぶ**
- **Context**: 対応機種（`UIRequiredDeviceCapabilities`）は、アップデートでは緩めることしかできない（Apple のドキュメントで確認 2026-12-13）。手で遊んだ 5 回の最大メモリは 521〜1,766MB で、原因は未確認
- **Alternatives**: A 広く（今の `arkit` だけ・iOS 18 以上）／B 狭く（`iphone-performance-gaming-tier`: iPhone 15 Pro 以降と 16 以降）／C 最低 iOS を上げる
- **Selected Approach**: この設計では決めない。`[RP]` に残りメモリの欄を足し、16 Pro での上限と余りを読んでから、下の表をオーナーに出して選んでもらう
- **Rationale**: B は後から広げられるが、A は後から狭められない。一方で B は届く端末が半分前後に減る見積もりで、価値の一行（ストアで落とした 1 人）に効く。数字なしで選ぶと、どちらに転んでも根拠が残らない
- **Trade-offs**: 16 Pro の数字から他の機種の上限は分からない。そこは未確認のまま選ぶことになる

| 案 | 届く端末（見積もり） | 落ちる恐れ | 後から変えられるか |
|---|---|---|---|
| A 広く | iOS 18 以上＝ iPhone の約 93%（Apple の公表 2026-06） | メモリ 3GB の機種（XR・SE 第 2 世代）は上限が約 1.5〜1.8GB という非公式の報告があり、手で遊んだ回の最大 1,766MB が届く | 狭められない |
| B 狭く | iPhone 15 Pro 以降。稼働の 40〜60%（第三者の推定。確かさは低い） | 確認機（16 Pro）と同じメモリ 8GB の機種だけになる | 広げられる |
| C iOS 26 以上 | 約 79%（同上の公表） | XR は外れるが、SE 第 2 世代（3GB）は残る | 最低 iOS は後からも上げられる |

**選ばれたもの（2026-12-27、オーナー）**: A 広く（iOS 18 以上の iPhone すべて。今の設定のまま）。
理由: 影なしの直しで、1 周の最大メモリが 1,000MB 台から約 400MB に下がり（16 Pro）、3GB の機種の上限（非公式の報告）にも余裕ができた。16 Pro 以外の機種の fps とメモリは未確認のまま。

## System Flows

作業の並びと、人の判断点。Claude だけで進む作業を先に走らせ、オーナーの番は選択式の 1 回ずつにまとめる。

```mermaid
graph LR
    A[設定と小さな追加 要件3 4 5 6 8 10] --> B[名前とアイコンの候補 要件2]
    B --> H1{オーナーが名前とアイコンを選ぶ}
    H1 --> C[名前の反映 帰り道 要件2 7]
    C --> D[ストアの文と画像 要件9]
    O1[オーナーが m2 を2つ答える 要件1] --> J[判定を記録]
    A --> E[計測つきのビルドを入れる]
    E --> O2[オーナーが遊ぶ 試作も同じ回で]
    O2 --> F[ログを取り出して判定 要件8 11]
    F --> H2{オーナーが対応機種を選ぶ}
    D --> H3{申請に進むかを聞く}
    H2 --> H3
    J --> H3
```

## Requirements Traceability

| 要件 | 実現するもの | 確かめ方 |
|---|---|---|
| 1.1〜1.5 | 今 iPhone にあるビルドの結果画面。確認ページ p2-q1 | オーナーの 2 つの数字 → `device-checks.md` に記録 |
| 2.1〜2.6 | 名前の候補表（iTunes Search API の検索結果つき）、アイコンの候補画像、`AppInfo.displayName` | 画面に出る文字としての仮名の直書きが 0 件（`App/` の Swift の文字列を `grep`。ターゲット名・Bundle ID・コマンドの中の名前は対象外） |
| 3.1 | `App/Resources/PrivacyInfo.xcprivacy` | ビルドした `.app` の中にファイルがある |
| 3.2〜3.3 | `TitleView` のリンク（`AppInfo.privacyPolicyURL`） | Simulator の画面を撮る |
| 3.4〜3.6 | ポリシーの本文（置き場所はオーナーが選ぶ） | 本文の 3 文を、コードの動きと 1 行ずつ照らす |
| 4.1〜4.4 | `project.yml` の 2 つのキー | ビルドした Info.plist を `plutil -p` で読む。保存は `make sim-ui`（Simulator で 2 回続けて押す画面テスト）と、実機のチェック表 |
| 5.1〜5.3 | `ScanOverlay` の 1 行 | Simulator の画面テスト（`make sim-ui`）: スタート前に出る・始めたら消える・2 周目も出る |
| 6.1〜6.5 | `PaintCore.Tatami`、`ResultView`、`ShareImage` | `TatamiTests`、`ShareImageTests` |
| 7.1〜7.3 | `ShareImage.compose` の帯 | `ShareImageTests`（大きさ・帯） |
| 8.1〜8.3 | `MetricsLog`、`[RP]` の新しい欄、`scripts/test_judge_log.py` | テスト＋実機のログ 1 本 |
| 8.4〜8.7 | 上の表と、オーナーへの選択式の質問 | 選んだ結果をこの文書に書き足す |
| 9.1〜9.5 | `store/` の文案とスクリーンショットの案 | 禁止語の `grep`、Apple のページを読んだ日付 |
| 10.1〜10.5 | `Makefile`、`.device`、`.gitignore` | 端末 ID の `grep` が 0 件。`.device` が空のときと有るときの 2 回 |
| 11.1〜11.7 | ブランチ `spike/ink-video`（merge しない）、`spike-ink-video.md` | 実機のログを `make judge-log` で判定 |
| 13.1〜13.7 | `PaintCore.PlayHistory`・`BestScoreStore` の記録、`RecordsView`、`ResultView` の 1 行 | `PlayHistoryTests`・`BestScoreStoreTests`・`GameModelTests`、Simulator の画面（0 件・1 件・いっぱい） |
| 13.8〜13.9 | この節の範囲、`store/privacy-policy.md`・`docs/privacy-policy.html` | `git diff --stat`、ポリシーの文とコードを照らす |
| 12.1〜12.5 | この文書の Non-Goals、確認ページ | 各タスクの終わりに範囲の外の変更が無いかを `git diff --stat` で見る |

## Components and Interfaces

### PaintCore

#### Tatami
**Responsibility & Boundaries**
- **Primary Responsibility**: m² を畳の数に換算する
- **Data Ownership**: 換算の値（1 畳 = 1.62 m²）

**根拠**: 不動産の広告では「1 畳あたり 1.62 m² 以上」で表す決まりがある。不動産会社の解説 3 件で確認した（2026-12-13）。規約の条文そのものは未読。

**Contract Definition**
```swift
public enum Tatami {
    /// 1 畳の広さ（m²）。
    public static let squareMeters: Float = 1.62
    /// m² を畳の数にする。負の値と非数は 0 にする。
    public static func count(squareMeters: Float) -> Float
}
```
- **Preconditions**: なし（どんな値でも落ちない）
- **Postconditions**: 0 以上の値を返す。1.62 を渡すと 1.0
- 小数 1 桁の文字（「約 3.3 畳ぶん」）も `Tatami.text(squareMeters:)` として PaintCore に置いた（2026-12-13 実装時に変更。結果画面と共有画像で同じ文字を使い、Mac でテストできるため）

### App

#### AppInfo
**Responsibility & Boundaries**
- **Primary Responsibility**: アプリの名前と、プライバシーポリシーの URL を 1 か所で返す

```swift
enum AppInfo {
    /// ホーム画面と同じ名前（Info.plist の表示名）。
    static var displayName: String { get }
    /// ポリシーのページ。置き場所が決まるまでは nil で、リンクを出さない。
    static var privacyPolicyURL: URL? { get }
}
```
- **Integration Strategy**: 5 か所の直書きを `AppInfo.displayName` に置き換える。`project.yml` のカメラの説明文は名前を含まないので変えない
- ポリシーの URL が nil の間は申請に進めない（要件 3.2）。完了の確認で nil でないことを見る

#### TitleView・ScanOverlay・ResultView（既存に足す）
- `TitleView`: 下端に「プライバシーポリシー」の小さなリンク。押すと Safari で開く
- `ScanOverlay`: スキャン中とスタート前の両方に、1 行「まわりの人や物に気をつけて遊んでください」。`ScanOverlay` はプレイ中に出ないので、始まると消える（要件 5.2）
- `ResultView`: m² の下に「約 3.3 畳ぶん」。引数に畳の数を足す

#### ShareImage（既存を広げる）
```swift
enum ShareImage {
    static func compose(photo: UIImage, areaText: String, subText: String?, title: String, hint: String?) -> UIImage
}
```
- `subText`: 「約 3.3 畳ぶん」。`hint`: 帰り道の 1 行
- 帰り道の文は「App Store で「<名前>」を検索」。ストアの URL と QR コードは入れない（要件 7.2。URL は公開後にしか決まらない）
- 帯の高さは今の 14% のまま。文字が 3 行になるので、大きさの配分はテストで読める大きさを確かめて決める

#### MetricsLog（新規・Debug のみ）
**Responsibility & Boundaries**
- **Primary Responsibility**: `[RP]` の行を、標準出力と端末内のファイルの両方に出す
- **Data Ownership**: `Documents/rp-logs/` の中のファイル

```swift
#if DEBUG
final class MetricsLog {
    /// directory と now を外から渡せる（テスト用）。古いファイルを消して、新しい 1 本を開く。
    init(directory: URL, now: Date, keep: Int = 10)
    func write(_ line: String)
}
#endif
```
- ファイル名は `rp-yyyyMMdd-HHmmss.log`。同じ秒に 2 回起動したら、後ろに `-2` を付ける
- 書き込みに失敗しても遊びは止めない（標準出力には出る）
- `[RP]` に足す欄: `leftMB`（`task_vm_info` の `limit_bytes_remaining`）、`gfxMB`（`ledger_tag_graphics_footprint`）。どちらも SDK のヘッダーで名前を確認した（2026-12-13）。`gfxMB` が画面の描画に使うメモリを全部含むかは未確認
- Simulator では 2 つとも 0 のまま出る（2026-12-13 に確認）。実機で値が入るかは未確認（Task 8.3 で最初のログを読んで確かめる）。判定スクリプトは、この 2 つを合否に使わず INFO として出し、全部 0 のときは「値が取れていない」と出す
- 実装で変えた点（2026-12-13）: `now` の既定値は今の時刻。開けたファイルを `fileURL` で読める（開けなければ nil）。同じ秒の 3 本目は `-3`。ログ以外のファイルは消さない
- アプリの中では `MetricsLog.shared` の 1 つだけを使う。ゲーム画面とそのコントローラーは「あそぶ」のたびに作り直されるので、画面ごとに持つと 1 回の起動で何本もできるため（Simulator で、ゲーム画面を 2 度作る流れを 2 回起動して 2 本と確認）
- 今開いた 1 本は、古いファイルを消すときの候補から外す。端末の時計が戻ると、名前の上では古く見えて消されるため（テストで、時計を 1 日戻した後の起動を 3 回続けて確認）。時計が戻った後は、戻る前のファイルが名前の上で新しいまま残り、戻った後のファイルから先に消える（そのまま）
- 製品向けの設定（Release）でビルドしたアプリに `MetricsLog` の型と `leftMB` の行が入っていないことを、`strings` で確かめた（Debug は 49 件と 1 件、Release は 0 件と 0 件。2026-12-13）
- 製品のビルドには入らない（`#if DEBUG`）。Debug でも保存するのは数字だけで、画像は含めない

### Settings

#### project.yml
足すキー（どちらも Info.plist の生成の設定として書く）:
- `INFOPLIST_KEY_NSPhotoLibraryAddUsageDescription`: 「撮った画像を写真に保存するために使います」
- `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption`: NO

この書き方で生成された Info.plist に 2 つとも入ることを、Simulator 向けのビルドを `plutil -p` で読んで確かめた（2026-12-13。暗号化の申告は false と出る）。

写真保存の説明文が無いときの今の iOS の動き（選択肢が出ない／落ちる）は未確認。説明文を足した後の動きは、Simulator（iOS 26.x・日本語）で確かめた（2026-12-13、`make sim-ui` を 2 周）: 1 回目に許可の画面が出て、説明文「撮った画像を写真に保存するために使います」が載る。2 回続けて保存でき、写真は 8 → 10 枚に増え、2 回ともプレビューに戻った。実機では未確認（Task 8.2 のチェック表）。

#### PrivacyInfo.xcprivacy
- 置き場所: `App/Resources/PrivacyInfo.xcprivacy`
- 中身: 追跡しない／集めるデータなし／使う API は UserDefaults・理由 `CA92.1`（自アプリだけが読むデータ。Apple の原文で確認 2026-12-13）
- XcodeGen 2.44.1 は、このファイルをアプリの中に入れる（2026-12-13 に、ビルドした `.app` の中にあることを確認）

#### Makefile・.device
- `DEVICE` は `.device` から読む。`.device` は `.gitignore` に入れる
- `device-install`・`device-log`・`device-pull` の前に、`.device` が無いか空なら、作り方（`xcrun devicectl list devices` で見て、1 行で書く）を出して止まる（手順は終了コード 1、`make` は 2 を返す。2026-12-13 に、無い・空・有るの 3 通りで確認）
- 足すコマンド: `make sim-ui`（Simulator で画面を押すテスト 3 本: 共有シートの「画像を保存」を 2 回／安全の一言がスタートの前に出て、始めたら消える／2 周目にも出る。ふだんのテストとは別の scheme `RoomPaintUITests`。2026-12-13 に追加）
- 実機向けのビルド（`make build`）は通る（2026-12-13。申告ファイルと 2 つのキーが入り、署名も付く）。実機では動かしていない
- 足すコマンド: `make device-pull`（実機での取り出しは未確認。Simulator の中にできたログを同じ置き場所に置き、判定コマンドに通せることは確認した。2026-12-13。`Documents/rp-logs/` を `build/rp-logs/` に取り出す。`devicectl device copy from --domain-type appDataContainer` を使う）
- 最初のコミット（82a0fc3）に残る端末 ID は、この設計では触らない。初めて push する前に、履歴から消すかをオーナーに選択式で聞く

### 素材と文書（コードの外）

| もの | 置き場所 | 作る人 | 決める人 |
|---|---|---|---|
| 名前の候補（3 つ以上・検索結果つき） | 確認ページ | Claude | オーナー |
| アイコンの候補（3 つ以上・29pt の見え方つき） | 確認ページ（`generating-app-icon-candidates` スキル） | Claude | オーナー |
| プライバシーポリシーの本文 | オーナーの他のアプリの置き場所を調べて候補にし、オーナーが選ぶ | Claude | オーナー（公開の許可） |
| 正式な Bundle ID・リポジトリ名の変更 | 名前が決まった後に、それぞれ選択式で聞く | Claude | オーナー |
| ストアの文（日本語） | `store/ja/` | Claude | オーナー |
| スクリーンショットの案 | `store/screenshots/`（家の中が写るものは git に入れない） | オーナーが撮る／Claude が整える | オーナー |
| 年齢区分の答えの案 | `store/age-rating.md` | Claude | オーナー |

- ストアの必須の項目と画像の大きさは、書く前に Apple の今のページを読む（未確認）
- 年齢区分: 今の画面には銃の形のものが無い（照準の記号と丸いボタンだけ）。この前提が変わる変更は、この spec では入れない
- ビルドのアップロードの方法（Xcode Cloud／手で Xcode から／Claude が許可を得て実行）は、申請に進むときにオーナーへ聞く

### 試作（spike/ink-video）

| 段 | 何を試す | go の線 |
|---|---|---|
| 0〜15 分 | 結果画面で、背景を単色にして 1 枚撮り、カメラ映像に戻す | 画像の背景が単色で、インクが写り、戻った後もカメラ映像が出る。ちらつきが目で分からない |
| 15〜60 分 | 遊んでいる間、0.5 秒に 1 枚ずつ画面を取り、終わったら 8 秒の動画にする | 置きっぱなしの自動連射 3 周のうち 1 周だけ録る。その周の平均が 50fps 以上で、周の終わりのメモリが同じ起動の録らない周の +100MB 以内 |

- 背景を単色にすると映像が消えるという情報は、2022 年の開発者の投稿 1 件だけ（未確認）
- 動画の取り方は、まず `ARView.snapshot` を間引いて使う。重ければ ReplayKit の「直前 15 秒を書き出す」機能を次の候補にする（書き出しは最大 15 秒。Apple のドキュメントで確認 2026-12-13）
- 試作でも、録画中の印を画面に出し、始める前に同意のスイッチを置く（審査 2.5.14・要件 11.3）。製品に入れるかは、結果を見てオーナーが選ぶ
- 試作のコードは `spike/ink-video` に置き、`feature/room-paint-v1` には結果の文書だけを入れる
- 比べる相手を同じ起動の中の周にするのは、手で遊ぶ回のメモリが回ごとに 521〜1,766MB と開くため（音なしの自動連射 3 周は 1,251〜1,270MB で揃っていた）
- 自動連射は Mac から起動するので、オーナーに頼むのはロックの解除だけ

## Error Handling

| 起きること | 扱い |
|---|---|
| ログのフォルダが作れない・書けない | 無視して続ける。標準出力のログは出る |
| 面積が負の値・非数 | 畳の数は 0.0 |
| ポリシーの URL が無い | リンクを出さない。完了の確認で止める |
| `.device` が無い・空 | 作り方を出して止まる（`make` は 0 以外で終わる） |
| 写真への追加が許可されない | iOS の共有シートの動きに任せる。アプリは落ちない |
| 試作が時間切れ・線の外 | no-go と記録して、製品には入れない |

## Testing Strategy

### Unit Tests（PaintCore・Mac）
- `Tatami`: 1.62 → 1.0／0 → 0／負の値と非数 → 0／実機に近い値（5.32 → 約 3.28）
- 既存の 25 件が通ったまま

### App Tests（Simulator）
- `ShareImage`: 大きさが変わらない／帯が描かれる／`subText` と `hint` が nil でも落ちない
- `MetricsLog`: 1 回目の起動でファイルが 1 本できる／**11 回目の起動まで進めて**、残るのが新しい 10 本である／同じ秒の 2 回目は別の名前になる／書けないフォルダを渡しても落ちない
- `AppInfo`: 表示名が空でない

### スクリプト
- `scripts/test_judge_log.py`: `leftMB`・`gfxMB` がある行と無い行で、同じ判定になる
- `Makefile`: `.device` が無いとき止まる → 書いた後は進む、の 2 回を続けて確かめる

### 記録一覧のテスト（要件 13・2026-12-19）
- `PlayHistoryTests`（Mac）: 上限で古い回が消える（50→51→52 件と 2 周目まで）・自己ベストの回は消えない・同じ面積は先の回が上・時計を戻しても「さいきん」は遊んだ順・順位（10 位以内／11 位以下で nil）・非数の面積は 0
- `BestScoreStoreTests`（Mac）: 記録が新しいインスタンスでも残る・壊れたデータ（型違い・壊れた JSON・1 件だけ壊れた配列・上限より多い配列）を読んでも落ちず、次の回から書ける・ランキングの 1 位と自己ベストが同じ
- `GameModelTests`（Simulator）: 結果 → もう一回 → 結果で 2 件・順位が付く

### Simulator での確認（Claude）
- タイトルのリンク、スキャン画面の 1 行、結果画面の畳を画面に撮る。合図: `debugTitle`（タイトル）／`forceGame`（スキャン）／`forceGame debugReady`（スタートの前）／`forceGame debugResult`（結果。`debugZero` を足すと 0m²）／`forceGame debugShare`（共有のプレビュー）。合図が効くのは、起動して最初のゲーム画面だけ（2 周目は素のまま）。`debug…` の合図は Debug のビルドだけで効く（製品向けのビルドを `debugTitle` つきで起動し、「この端末では遊べません」が出ることを確認）。起動から 12 秒以上待って撮る（6 秒では起動画面の白が写った。2026-12-13）
- `make sim-smoke` を、実機に渡す前に毎回

### 実機での確認（オーナー・1 枚のチェック表）
- 面積の 2 つの数字（要件 1）。アプリの数え方での見積もり（`sim_square.py`・2026-12-13）: 同じ所を 60 秒 → 0.08〜0.34m²／1m 四方を印の 10cm 内側まで → 0.86〜1.12m²／印いっぱいまで → 1.21〜1.52m²。線は 1.0m² 未満と 0.8〜1.2m²
- 「撮る → 共有 → 画像を保存」を **2 回続けて**。写真アプリに 2 枚入るか（2 回目で画面が閉じるという未確認の報告があるため）
- 計測つきのビルドで 1 ラウンド遊ぶ（ログは後で Claude が取り出す）
- 頼んだ日と判定が出た日を `.kiro/specs/room-paint/device-checks.md` に書く（要件 12.4）

## 記録一覧（要件 13・2026-12-19 に足した）

範囲はオーナーが issue 3 で決めた（端末の中の記録一覧を入れる・Game Center は入れない）。下の細部（件数・並び・文言）は Claude が決めたもので、オーナーの承認はまだ。

### PaintCore

#### PlayHistory（新規）
```swift
public struct PlayRecord: Codable, Equatable {
    public let date: Date      // 表示にだけ使う
    public let area: Float     // m²。非数・負の値は 0 にして残す
    public var tatami: Float   // Tatami.count(squareMeters: area)。保存しない
}
public struct PlayHistory: Equatable {
    public static let capacity = 50     // 残す回の上限
    public static let rankingSize = 10  // ランキングに出す数。この 10 件は上限で消さない
    public private(set) var records: [PlayRecord]  // 遊んだ順（古い方から）
    public mutating func append(_ record: PlayRecord)
    public var recent: [PlayRecord]     // 新しい順
    public var ranking: [PlayRecord]    // 面積の大きい順。同じ面積は先に遊んだ回が上
    public var rankOfLatest: Int?       // 最後に足した回の順位（1 から）。10 位より下・0 件なら nil
}
```
- 並べ替えは「面積の大きい順、同じなら遊んだ順の早い方」。日時ではなく遊んだ順で比べるので、時計を戻されても並びは崩れない（要件 13.4・13.7）
- 上限を超えたら、ランキング 10 件に入らない回のうち、いちばん古い回を 1 件消す（要件 13.2）。上位 10 件は残るので、ランキングの 1 位は自己ベストと同じ回になる
- 0 m² の回も残す（遊んだ事実なので「さいきん」に出す。ランキングでは下に並ぶ）

**上限を 50 件にした根拠**: 1 件は JSON で 50 バイト前後で、50 件でも約 2.5KB（UserDefaults に置く量として小さい）。家族で 1 日 5 回遊んで、約 10 日分の「さいきん」を振り返れる。上位 10 件は消えないので、何回遊んでもランキングは崩れない。数字は見積もりで、実際の遊ぶ回数は未確認。

**畳の数を保存しない理由**: 面積から毎回同じ換算（1 畳 = 1.62 m²）で出せる。2 つ持つと食い違う恐れが出る。

#### BestScoreStore（既存に足す）
- `record(_ area: Float, at date: Date = Date()) -> Bool`: 今までどおり自己ベストと遊んだ回数を書き、同じ回を `PlayHistory` に足して、キー `playHistory` に JSON で書く
- `history: PlayHistory`: キー `playHistory` を読む。読めない（型が違う・JSON が壊れている）ときは 0 件。配列の中の 1 件だけ壊れているときは、その 1 件だけを飛ばす。上限より多いときは読むときに削る（要件 13.6）
- `replaceHistory(_:)`: Simulator の確認用（Debug の合図から呼ぶ）
- 保存先は今までどおり UserDefaults だけ。`PrivacyInfo.xcprivacy` の申告（UserDefaults・`CA92.1`）は変わらない

**前からの自己ベスト**: 記録一覧を足す前に遊んだ端末（オーナーの iPhone）では、自己ベストはあるのに記録は 0 件から始まる。ランキングの 1 位が「ベスト」より低く見えることがある。日時の分からない回を作り話で足すことはしない。v1 は未公開なので、影響はテストに使った端末だけ（決めておいたこと）

### App
- `GameModel.lastResult` に `rank: Int?` を足す。記録を書くのは今までどおり `tick` の 1 か所で、1 ラウンドに 1 回（要件 13.1）
- `ResultView`: 「ベスト」の下に「きろく N い」（`rank` が nil なら出さない。要件 13.5）
- `TitleView`: 「あそぶ」の下に「きろく」のボタン。押すとシートで `RecordsView`
- `RecordsView`（新規）: 上に「ランキング／さいきん」の切り替え。各行は順位（ランキングのみ）・面積・畳・日時（`M/d HH:mm`）。0 件なら「まだ きろくが ありません」
- 共有画像・ストアの文には順位を入れない（要件 13.8）

### Simulator の合図（Debug のビルドだけ）
- `debugRecords0`／`debugRecords1`／`debugRecordsFull`: 起動時に記録を 0 件・1 件・50 件に置き換える（`debugResult` を毎回流すと、`UserDefaults.standard` に記録が 1 件ずつ増えるため、前の状態に頼らない）
- `debugOpenRecords`: 起動してすぐ「きろく」を開く（`simctl` では押せないため）。`debugRecordsRecent` を足すと「さいきん」から開く
- 置き換えると自己ベストも記録の 1 位に揃える（画面の確認で食い違わないため）

### プライバシー
- ポリシーの「端末に保存するもの」に「遊んだ回の記録（日時と面積。最大 50 回）」を足す（要件 13.9）。端末の外には送らないので、App Store の「集めるデータ」は「なし」のまま
- 公開中のページ（`origin/gh-pages`）を書き換えるのはオーナーの許可の後。手元の `docs/privacy-policy.html` と `store/privacy-policy.md` だけを直す

## Security Considerations
- カメラ映像は端末の外に出さない。足すログは数字だけで、Debug のビルドにしか入らない
- ポリシーの本文は、アプリの動きと同じ 3 文に限る。動きを変えるときは、先に本文を直す（要件 3.6）
- 端末の ID を git に入れない。設計書・計画書にも書かない

## Performance
- 足す画面の部品は文字だけで、毎フレームの処理は増やさない
- ログのファイル書き込みは 1 秒に 1 行。書き込みで fps が落ちないことを、計測つきのビルドの最初の実機ログで見る（平均 50fps 以上）
