# 年齢区分の答えの案（2026-12-14）

状態: validating（App Store Connect にはまだ入れていない。入れるのは、オーナーに聞いてから）。

- 出典: Apple「Age ratings values and definitions」（2026-12-14 に `curl` で取り、本文を読んだ。原文）
  https://developer.apple.com/help/app-store-connect/reference/age-ratings-values-and-definitions/
- 区分は Apple が答えから計算する。下の「見込み」は、ページの定義に当てはめた見立て
- 未確認: App Store Connect の質問の画面そのもの（質問の並びや言い回し、ページに無い質問があるか）は見ていない

## 見込み: 4+

ページの 4+ の定義は「contain no objectionable material」。下の答えは、どれも「なし」になる。

## 答えの案

| 分類 | 項目 | 答えの案 | 根拠（コード・画面） |
|---|---|---|---|
| In-App Controls | Parental Controls | なし | 保護者向けの設定は無い |
| In-App Controls | Age Assurance | なし | 年齢を確かめる仕組みは無い |
| Capabilities | Unrestricted Web Access | なし | アプリの中にブラウザは無い。ポリシーのリンクは Safari（アプリの外）で開く（`TitleView` の `Link`） |
| Capabilities | User-Generated Content | なし | 利用者が作ったものを、アプリの中でほかの人に配る仕組みは無い。撮った画像は、本人が共有シートで送るだけ |
| Capabilities | Social Media | なし | フィードも、ほかの人の投稿も無い |
| Capabilities | Messaging and Chat | なし | 利用者どうしがやりとりする機能は無い |
| Capabilities | Shared Location | なし | 位置情報を使わない |
| Capabilities | Advertising | なし | 広告のライブラリを入れていない（`project.yml` の packages は自前の `PaintCore` だけ） |
| Mature Themes | Profanity or Crude Humor | なし | 画面の文字は、名前・時間・面積・案内だけ |
| Mature Themes | Horror/Fear Themes | なし | 同上 |
| Mature Themes | Alcohol, Tobacco, or Drug Use or References | なし | 同上 |
| Mature Themes | Dating and Relationships | なし | 人とつながる機能も、話し相手のキャラクターも無い |
| Medical or Wellness | Medical or Treatment Information | なし | 医療・健康の内容は無い |
| Medical or Wellness | Health or Wellness Topics | なし | 同上 |
| Sexuality or Nudity | 3 項目とも | なし | 該当する絵・文字が無い |
| Violence | Cartoon or Fantasy Violence | なし（下の「迷う所」を参照） | 争いも、傷つく相手もいない。カメラに映った面（床・壁・物の上）に、ペンキの絵を重ねるだけ。人に向けると、その手前に重なって見えることがある（2026-12-14 に実機の画像で確かめた） |
| Violence | Realistic Violence | なし | 同上 |
| Violence | Prolonged Graphic or Sadistic Realistic Violence | なし | 同上 |
| Violence | Guns or Other Weapons | なし（下の「迷う所」を参照） | 画面に出る絵は、照準の丸（`plus.circle`）・丸いボタン・カメラの絵だけ。銃や武器の形のものは無い |
| Chance-Based Activities | Gambling / Simulated Gambling | なし | 賭ける仕組みは無い |
| Chance-Based Activities | Contests | なし | ほかの人と競う催しは無い。記録は、端末の中の自己ベストだけ |
| Chance-Based Activities | Loot Boxes | なし | 買うものが無い |

## 確かめたこと（2026-12-14）

- 画面で使っている絵（SF Symbols）は 3 つ: `plus.circle`（照準）・`camera.fill`・`camera.metering.unknown`（`grep -rhoE 'systemName: *"[^"]+"' App`）
- 画面の文字に、銃・弾・武器・敵・倒す、に当たる語は無い（`grep`）。ボタンの文言は「長押しでぬる」（2026-12-14 に「長押しで発射」から替えた。画面テスト `FireButtonLabelUITests` で確かめている）
- 遊んでいる最中の画面: `store/age-rating/play-sim.png`（Simulator。カメラの映像とペンキは写っていない。残り時間・面積・照準の丸・丸いボタンだけ）
- 未確認: 実機の画面（カメラの映像の上に、ペンキのしぶきが出る）。しぶきの形は丸いかたまりで、銃や武器の形のものは足していない（コードを読んだだけ）

## 迷う所

- 「Cartoon or Fantasy Violence」の定義は「Physical conflict or harm of an exaggerated or fantastical nature」。このアプリには争いも害も無いので「なし」とした。ただ、照準を合わせてペンキを飛ばす遊びなので、審査で「Infrequent」と見られる恐れは残る。そのときの区分は 9+（ページの 9+ の定義に「Infrequent cartoon or fantasy violence」がある）
- 「Guns or Other Weapons」の定義は「References to or depictions of guns, weapons, or objects that may cause bodily harm」。画面に銃や武器は無いので「なし」とした
- ボタンの文言は、オーナーが「長押しでぬる」に替えると選んだ（2026-12-14）。撃つことを思わせる言葉は、画面から無くなった

## 地域ごとの区分

ページには、オーストラリア・ブラジル・韓国・ベトナムの決まりがある（4 つとも表を読んだ）。どれも「なし」のときは、いちばん下の区分になる見込み。

| 地域 | 「なし」のときの見込み | 上がるきっかけ（このアプリに近いもの） |
|---|---|---|
| オーストラリア | 共通の区分のまま | ルートボックス・賭けのまねごと（どちらも無い） |
| ブラジル | AL | 「Infrequent cartoon or fantasy violence」と見られると A6 |
| 韓国 | All | 「Infrequent cartoon or fantasy violence」でも All のまま |
| ベトナム | 00+ | 「Infrequent cartoon or fantasy violence」と見られると 12+ |

## 決めること（オーナー）

- 「子ども向け（Kids）カテゴリ」には入れない案。入れると決まりが増える（未確認: 決まりの中身は読んでいない）
