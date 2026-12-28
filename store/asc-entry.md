# App Store Connect に入れるものの一覧（2026-12-28 の案）

状態: validating。まだ何も入れていない。オーナーが一覧を見て OK を出してから入れ、画面で読み戻す。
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
