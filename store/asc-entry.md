# App Store Connect に入れるものの一覧（2026-12-28 の案）

状態: 2026-12-28 14:41（日本時間）に 1.0 (1) を審査へ提出し、12-30 07:03 に 1 回で通過、07:39 にオーナーの OK で公開（配信準備完了）。タグ `v1.0` は 5accc2d。
アプリ ID 6852934495、版 1.0、ビルド 1（main の 5accc2d）。登録と TestFlight への配信は済み。

| 項目 | 入れるもの | 根拠 |
|---|---|---|
| 名前 | なん畳ぬれる？ | 登録済み |
| サブタイトル | `ja/subtitle.txt` | 14 文字（上限 30） |
| プロモーション用テキスト | `ja/promotional_text.txt` | 85 文字（上限 170） |
| 説明 | `ja/description.txt` | 上限 4,000 文字に収まる |
| キーワード | `ja/keywords_chars.txt`。画面で上限を超えたら `ja/keywords_bytes.txt` | 数え方は入力の画面で確かめる |
| スクリーンショット | `screenshots.md` の 4 枚。1320 × 2868 の組。画面が求めたら 1206 × 2622 の組も | 2026-12-28 にオーナーが決定 |
| サポート URL | https://es0612.github.io/NanjoNureru/ | 公開済み |
| プライバシーポリシー URL | https://es0612.github.io/NanjoNureru/privacy-policy.html | 2026-12-28 に更新 |
| カテゴリ | ゲーム（サブはファミリーとカジュアル） | 案。子ども向け（Kids）カテゴリには入れない |
| 年齢区分 | すべて「なし／いいえ」（見込み 4+） | `age-rating.md` |
| App のプライバシー | データを収集していない | 通信も計測も無い |
| 著作権 | 2026 AsaPapaLab | リピ筋に合わせる |
| 価格 | 無料。アプリ内の購入なし | |
| 配信する国 | 中国本土を外した全部 | リピ筋と同じ。画面は日本語だけ |
| コンテンツ配信権 | 第三者のものは含まない | 音は `scripts/make_sounds.py` で合成 |
| サインイン | 不要 | |
| 審査の連絡先 | ほかのアプリと同じ（ここには書かない） | |
| 公開のしかた | 審査に通った後、手動で公開 | |

## 審査メモ

リピ筋とふわふわシマエナガは、最初の審査で実機の画面収録と説明を求められた（Guideline 2.1、不具合の指摘ではない）。同じ往復を減らすため、下の文を最初から入れ、画面収録も付ける案にする。
収録は、アプリを開くところから 1 周遊んで結果を見るまで。人・ほかの人の名前・通知が写っていないことを確かめてから付ける。

> Nanjo Nureru? (なん畳ぬれる？) is a 60-second augmented reality painting game for iPhone. No sign-in or setup is needed.
>
> How to play: Launch the app and allow camera access. Tap "あそぶ" (Play) on the title screen, slowly point the camera at the floor or a wall until a surface is found, then tap "スタート" (Start). Hold the button to splash virtual paint where you aim, and walk around to find unpainted areas. After 60 seconds, the app shows the painted area in square meters and in tatami mats, a traditional Japanese measure of room size. From the result screen you can make one picture and share or save it. "きろく" on the title screen lists past rounds.
>
> Please test on a physical iPhone in a well-lit room. The game needs ARKit and does not run in the Simulator.
>
> Purpose and audience: a short, light game for anyone who wants to move around at home, alone or with family. A reminder to watch for people, objects and your footing is shown on the game screen.
>
> Privacy: Camera images are processed only on the device and are never sent. The app saves only the best score, the number of rounds, and a list of up to 50 rounds, all on the device. A picture leaves the app only when the user chooses to share or save it.
>
> External services: None. The app uses only Apple frameworks (ARKit, RealityKit, AVFoundation). There are no third-party SDKs, servers, analytics, ads, payments, or AI services. The app works the same in every region, and its interface is in Japanese. There are no in-app purchases.

## 入れて分かったこと（2026-12-28）

- キーワードは `keywords_chars.txt`（65 文字）で通った。必須の画像は 1206 × 2622 で、1320 × 2868 は任意だった（両方入れた）
- 年齢区分は 4+。Mac と Apple Vision Pro での配信は最初からオンだったのでオフにした（iPhone だけのアプリ。アップロードの後の ITMS-90984 も同じ話）
- プライバシーの「公開」は、回答が正確なことへの同意を伴う。次からは一覧に書いて、一緒に聞く
- 審査の欄は「動画を付ける → メモを書く → 保存」の順にする。動画を付けると、保存前のメモが元に戻った
- 審査メモの末尾に、付けた動画が直前の版の収録であることを足した
- 未確認: 韓国の分類番号が要るか（提出・公開の途中では聞かれなかった）

## 1.1 (2) の提出（2026-12-30 22:10 ごろ、日本時間）

- ビルド元は main の 74f0088（タグ `v1.1` は公開した後にここへ打つ）。画像 4 枚・「新機能」の文・ビルド 2 を入れ、手動公開で審査へ。「審査待ち」まで確認
- 新しい版を作ると、文・連絡先・審査メモは引き継がれたが、審査用の動画は引き継がれなかった。メモには「付けた動画は」の説明だけが残っていた。同じ動画を付け直し、1.0 の収録で遊び方は同じ、と書き足した
- 画像は、任意の大きい枠（1320 × 2868）に入れた 1.0 の 4 枚も引き継がれる。必須の枠だけ替えると古い絵が残るので、前の版で使った大きさを全部用意する
- 新しい質問は出なかった
- 12-31 04:41 に 1 回で通過し、2027-01-01 09:09 にオーナーの OK で公開（配信準備完了）。`main` は次の版 1.1.1 (3)
