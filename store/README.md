# ストアに出すもの（下書き）

状態: validating。2026-12-28 にアプリを登録し、1.0 (1) を TestFlight に届けた。文や画像はまだ入れていない（入力と申請は、オーナーに聞いてから）。入れるものの一覧は `asc-entry.md`。

## ファイル

| ファイル | 中身 | 上限（Apple のページ） | 今の長さ |
|---|---|---|---|
| `ja/name.txt` | 名前。決まるまで空き（候補は `names.md`） | 2〜30 文字 | — |
| `ja/subtitle.txt` | サブタイトル | 30 文字 | 14 文字 |
| `ja/promotional_text.txt` | プロモーション用テキスト | 170 文字 | 85 文字 |
| `ja/description.txt` | 説明 | 4,000 文字 | 578 文字（2026-12-19 に記録一覧の 1 行で +8 字。578 の数え方は未確認） |
| `ja/keywords_bytes.txt` | キーワード（100 バイトに収めた版） | 「100 バイトまで」 | 100 バイト以内 |
| `ja/keywords_chars.txt` | キーワード（100 文字に収めた版） | 同上 | 65 文字・153 バイト |
| `privacy-policy.md` | プライバシーポリシーの本文と、コードとの照らし合わせ | — | — |
| `names.md` | 名前の候補と検索の結果 | — | — |

- キーワードを 2 つ用意した理由: Apple のページは「100 バイトまで」と書くが、日本語の 1 文字を何バイトと数えるかは未確認。入力の画面に出る残りの数を見て、どちらかを使う
- 名前が「なん畳ぬれる？」に決まった（2026-12-13）ので、言葉が重なる前のサブタイトル「60秒で、部屋を何畳ぬれる？」を「60秒のARペンキぬりゲーム」に替えた
- 説明の「同じ所を重ねてぬっても、広さは増えません」は、面積の実機確認（Task 8.1）が通ってから確定する
- 説明の「動く端末」は、対応機種を選んだ後（Task 8.3）に合わせて直す

## 必須の項目（2026-12-13 に Apple のページを読んだ）

読んだページ: App Store Connect ヘルプの「Platform version information」「App information」「Screenshot specifications」「Age ratings values and definitions」。
「原文」は、ページの文をそのまま読んだもの。「要約」は、ページが長く、要約を通して読んだもの（逐語では確かめていない）。

| 項目 | 必須か | 読み方 | このアプリの状態 |
|---|---|---|---|
| スクリーンショット | 必須 | 原文 | 4 枚を決定（2026-12-28。`screenshots.md`）。画像は Mac にあり、入力はまだ |
| 説明 | 必須 | 要約 | 下書きあり |
| キーワード | 必須 | 要約 | 下書きあり |
| サポート URL | 必須 | 要約 | https://es0612.github.io/NanjoNureru/ （2026-12-13 に公開。200 を確認） |
| 著作権 | 必須 | 要約 | 案は「2026 AsaPapaLab」（`asc-entry.md`） |
| 年齢区分 | 必須 | 原文 | 答えの案は `age-rating.md`（2026-12-14。見込みは 4+） |
| プライバシーポリシーの URL | iOS アプリは必須 | 要約 | https://es0612.github.io/NanjoNureru/privacy-policy.html （2026-12-13 に公開。200 を確認） |
| 新機能（What's New） | 最初の版では出ない | 要約 | 不要 |
| 名前・サブタイトル・カテゴリ・プロモーション用テキスト | ページに必須かどうかの記載を見つけられなかった | 未確認 | 名前は実際には要る。カテゴリの案は「ゲーム」 |

## スクリーンショット

- 原文: 「At least one screenshot for iPhone with Dynamic Island (medium display).」
- 同じページの表には、「iPhone with Face ID (large display)」の行に「Required if app runs on iPhone and screenshots for iPhone with Dynamic Island (large display) aren't provided」とある。上の文と表で、必須の大きさが 2 通りに読める。**どちらが要るかは未確認**で、App Store Connect の入力の画面で確かめる
- 大きさ（縦）: 中くらいの表示は 1179 × 2556 か 1206 × 2622（要約）。大きい表示は 1260 × 2736・1290 × 2796・1320 × 2868（原文）
- オーナーの iPhone 16 Pro で撮ると 1206 × 2622（中くらいの表示）になる
- 枚数は 1〜10 枚、形式は .jpeg・.jpg・.png、透明は不可（原文と要約）

## 年齢区分（読んだことの控え。答えの案は Task 12.3）

- 区分は 4+・9+・13+・16+・18+（要約）
- 「Cartoon or Fantasy Violence」「Guns or Other Weapons」は、どちらも「Infrequent」で 9+、「Frequent」で 13+（要約）
- どの質問にも当たらないときの区分は、12-13 の要約では見つからなかった。12-14 に原文を読み、4+ の定義が「contain no objectionable material」であることを確かめた（`age-rating.md`）
