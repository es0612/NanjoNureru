# Requirements Document

## Project Description (Input)
RoomPaint（仮名）v1.0 を App Store に出せる状態にする「申請準備」の spec。前提: 遊べる版は feature/room-paint-v1 にあり（.kiro/specs/room-paint/）、範囲は 2026-12-08 にオーナーが A 案で決定、2026-12-13 に進め方（並列）と追加 3 点を決定。

【出すために要る】
1. 面積の実機確認: 直した数え方（コミット 4de5cf7）を実機で確かめる。オーナーが結果画面の m² を 2 つ答える（同じ所を 60 秒／床の 1m 四方で 0.8〜1.2）。確認ページ https://claude.ai/artifact/5T4r6rWJsa3uVPawiRJMEE の p2-q1。
2. 名前・アイコン・Bundle ID: 仮名 RoomPaint は 5 か所に直書き、アイコンは画像なし。名前の条件は、壁色シミュレーターと被らない語、元になった有名ゲームの名前・用語を使わない。リポ名の変更はオーナーに改めて聞く。
3. プライバシー: PrivacyInfo.xcprivacy（UserDefaults・理由 CA92.1）、プライバシーポリシーの URL と、アプリ内からのリンク（審査 5.1.1(i)）。
4. ストアの文と画像（AR は実機で撮る。家の中が写る点の扱いを決める）。年齢区分は、銃の形のものを画面に出さない前提で答える。
5. 重さと対応機種: 手で遊んだ 5 回の最大メモリは 521〜1,766MB、原因は未確認。対応機種は初回リリースでしか絞れない（後からは緩めるだけ）ので、広く出すか狭く出すかをオーナーが選ぶ。12-06 の決定「LiDAR なし機種の確認はしない」はそのまま。実機ログに残りメモリ（limit_bytes_remaining）と画像系メモリの欄を足し、端末内のファイルにも残す（Debug のみ）。

【価値を強める（12-08 決定）】
6. スコアを畳で言う（「4.5 畳ぶん」）。
7. 共有画像に、アプリへ戻る手がかりを入れる。

【12-13 に足したもの】
8. 写真保存の説明文（NSPhotoLibraryAddUsageDescription）と、輸出の申告キー（ITSAppUsesNonExemptEncryption = NO）。
9. スキャン画面に「周りに注意」の一言（審査 1.4.5・Apple の AR 指針）。
10. 端末 ID を Makefile から未追跡のファイル（.device、.gitignore に入れる）へ移す。最初のコミット 82a0fc3 に残る ID を履歴から消すかは、push の前にオーナーへ聞く。

【試作（60 分の時間枠・go / no-go）】
11. 早回し動画（12-08 決定）。最初の 15 分で「インクだけの静止画」（カメラ映像を消して撮る。技術は未確認）を 1 枚試す。録画には同意と表示が要る（審査 2.5.14）。go の線: 平均 50fps・メモリ +100MB 以内。

【やらない】対戦・LiDAR モード・広告・ランキング（2026-12-19: 端末の中の記録一覧はやる。要件 13）・英語・始まりと終わりの演出・遊び方の説明（v1.1）。申請ボタンを押すこと、push・merge は、その時にオーナーへ聞く。

【物差し】3 人に説明なしで渡し、遊び切った人・自分からもう一回を押した人・自分から誰かに送った人を数える。実機確認を頼んでから判定が出るまでの日数（1 日以内）。

## Introduction

この spec は、遊べる版（`.kiro/specs/room-paint/`）を「App Store に申請を出せる状態」まで運ぶ。価値の一行は `product.md` のまま: ストアで落とした 1 人が、自分の部屋を 60 秒インクで塗りまくって、その絵を人に見せたくなる。

範囲の出どころは 3 つある。2026-12-08 にオーナーが選んだ A 案（出すための 5 つ＋価値 2 つ）、2026-12-13 の調査で足した 3 点（写真保存の説明文・ポリシーのアプリ内リンク・安全の一言）、同じ日に決めた進め方（Claude だけでできる作業を先に進め、実機はオーナーが数字を答える）である。

この文書の「未確認」は、書いた時点で出典や実機で確かめていないことを指す。設計か実装のときに確かめる。

## Requirements

### Requirement 1: 面積の数え方を実機で確かめる
**Objective:** オーナーとして、直した面積の数え方が実機でも正しいと分かりたい。スコア（m²）がこのゲームの商品そのものだから。

#### Acceptance Criteria
1. WHEN オーナーが同じ所を動かずに 60 秒撃ち続けた THEN RoomPaint アプリ SHALL 結果画面に 1.0m² 未満の面積を出す
2. WHEN オーナーが床の 1m 四方の印の中を、照準を印の 10cm 内側までにして、すき間なく塗った THEN RoomPaint アプリ SHALL 結果画面に 0.8〜1.2m² の面積を出す（2026-12-13 訂正: 印いっぱいまで塗ると、しぶきの半径と散らばりの分で 1.2〜1.5m² になる見積もりのため）
3. WHEN オーナーが確認ページ（p2-q1）に 2 つの数字を答えた THEN Claude SHALL その数字と判定を `.kiro/specs/room-paint/device-checks.md` に書き足す
4. IF どちらかの数字が線を外れた THEN Claude SHALL 申請の準備を進める前に、原因を調べるタスクを足してオーナーに知らせる
5. WHILE 2 つの数字が届いていない間 THE Claude SHALL この確認を待たずにできる要件（2〜10）を進め、面積の状態を validating と書く

### Requirement 2: 名前・アイコン・Bundle ID を確定する
**Objective:** ストアで探す人として、名前とアイコンを見て「部屋を塗るゲーム」だと分かりたい。壁の色選びのアプリと取り違えないために。

#### Acceptance Criteria
1. WHEN Claude が名前の候補を出す THEN 候補 SHALL 3 つ以上あり、それぞれ App Store（日本・米国）で同名と紛らわしい名前の検索結果を添える
2. IF 候補が、壁の色を試すアプリを思わせる語、または元になった有名ゲームの名前・キャラクター・用語を含む THEN Claude SHALL その候補を外す
3. WHEN オーナーが名前を選んだ THEN RoomPaint アプリ SHALL 表示名・タイトル画面・共有画像・カメラ拒否の案内・共有のプレビューの全てでその名前を使い、名前の定義は 1 か所にまとめる
4. WHEN Claude がアイコンの候補を出す THEN 候補 SHALL 3 つ以上あり、設定アプリの小さい表示（29pt）でも見分けられることを画像で示す
5. WHEN オーナーが名前を選んだ THEN Claude SHALL 正式な Bundle ID とリポジトリ名の変更を、それぞれ選択式でオーナーに聞く
6. IF オーナーがまだ名前を選んでいない THEN Claude SHALL Bundle ID・リポジトリ名・ストアの登録を変えない

### Requirement 3: プライバシーの申告とポリシー
**Objective:** 審査を受ける開発者として、プライバシーの必須項目を満たしたい。アップロードと審査で止まらないために。

#### Acceptance Criteria
1. WHEN アプリをビルドする THEN RoomPaint アプリ SHALL UserDefaults の利用理由（自アプリのデータだけ）を書いたプライバシーの申告ファイルを含む
2. WHEN 利用者がタイトル画面を開いた THEN RoomPaint アプリ SHALL プライバシーポリシーへのリンクを、探さなくても見つかる場所に出す
3. WHEN 利用者がそのリンクを押した THEN RoomPaint アプリ SHALL ポリシーのページを開く
4. WHERE プライバシーポリシーの本文 THE ポリシー SHALL 「カメラ映像は端末の外に出さない」「自己ベストと遊んだ回数だけを端末に保存する」「共有は利用者の操作でだけ行う」を、アプリの実際の動きと同じ内容で書く
5. WHEN Claude がポリシーの置き場所を決める THEN Claude SHALL オーナーの他のアプリの置き場所を調べ、公開する前に選択式でオーナーに聞く
6. IF アプリが将来データを端末の外に送るようになった THEN ポリシーと App Store の申告 SHALL その変更より前に書き直す

### Requirement 4: 権限の説明文と申告のキー
**Objective:** 遊んだ人として、撮った画像を写真に保存したい。共有がこのアプリの出口だから。

#### Acceptance Criteria
1. WHEN 利用者が共有シートで「画像を保存」を選んだ THEN RoomPaint アプリ SHALL 写真への追加の許可を求め、許可されたら画像を保存する
2. WHEN アプリをビルドする THEN RoomPaint アプリ SHALL 写真への追加の説明文と、暗号化を使っていないことの申告を設定に含む
3. WHEN Claude が説明文を足した THEN Claude SHALL Simulator で共有シートを開き、「画像を保存」が出て保存できることを確かめる
4. IF Simulator で確かめられなかった THEN Claude SHALL その項目を未確認と書き、オーナーへのチェック表に 1 行足す

### Requirement 5: 遊ぶ前の安全の一言
**Objective:** 初めて遊ぶ人として、歩き回る前に周りへ気を配るきっかけが欲しい。部屋の中で画面を見ながら動く遊びだから。

#### Acceptance Criteria
1. WHILE スキャン中またはスタートの前 THE RoomPaint アプリ SHALL 「周りに注意」を伝える 1 行を画面に出す
2. WHEN ラウンドが始まった THEN RoomPaint アプリ SHALL その 1 行を消し、プレイ中の表示を邪魔しない
3. WHERE この要件の範囲 THE RoomPaint アプリ SHALL 遊び方の説明や複数ページの案内を足さない（v1.1 に回した範囲）

### Requirement 6: スコアを畳で言う
**Objective:** 遊んだ人として、塗った面積の大きさを実感したい。人に言いやすくなるから。

#### Acceptance Criteria
1. WHEN ラウンドが終わった THEN RoomPaint アプリ SHALL 結果画面に、m² と一緒に畳の数（小数 1 桁）を出す
2. WHEN 利用者が共有する画像を作った THEN RoomPaint アプリ SHALL 画像にも畳の数を入れる
3. WHEN 面積が 0 THEN RoomPaint アプリ SHALL 畳の数を 0.0 と出し、落ちない
4. WHERE m² から畳への換算 THE 換算 SHALL PaintCore に置き、既知の値（例: 1 畳ぶんの m² → 1.0 畳）のテストを持つ
5. WHEN 設計を書く THEN Claude SHALL 1 畳を何 m² とするかを出典つきで決める（未確認）

### Requirement 7: 共有画像の帰り道
**Objective:** 共有された画像を見た人として、どのアプリで作ったのかを知り、たどり着きたい。

#### Acceptance Criteria
1. WHEN 利用者が共有する画像を作った THEN RoomPaint アプリ SHALL 画像に確定した名前と、ストアで探せる手がかりを入れる
2. IF ストアの URL がまだ決まっていない THEN RoomPaint アプリ SHALL 名前だけを入れ、存在しない URL や QR コードを入れない
3. WHEN 画像に手がかりを足した THEN 画像 SHALL 元の写真と同じ大きさを保ち、面積の文字が読める（既存のテストが通る）

### Requirement 8: 重さを測り、対応機種を選ぶ
**Objective:** オーナーとして、どの機種まで出すかを数字で選びたい。対応機種は初回のリリースでしか絞れないから。

#### Acceptance Criteria
1. WHILE Debug ビルドで動いている間 THE RoomPaint アプリ SHALL 1 秒ごとのログに、残りメモリと画像系のメモリを足して出す
2. WHILE Debug ビルドで動いている間 THE RoomPaint アプリ SHALL 同じログを端末内のファイルにも残し、Mac につながずに遊んだ回も後から読めるようにする
3. WHEN ログのファイルを読む THEN `make judge-log` SHALL 新しい欄があってもなくても、今までと同じ判定を出す
4. WHEN Claude が対応機種の案を出す THEN 案 SHALL 「広く出す」「狭く出して後で広げる」を、届く端末の割合の見積もり（確かさつき）と、落ちる恐れの根拠と一緒に並べる
5. WHEN オーナーが対応機種を選んだ THEN Claude SHALL 選んだ結果と理由を設計書に残す
6. IF メモリが増える原因が分からないまま THEN 設計書 SHALL 原因を未確認と書き、推測を事実として書かない
7. WHERE この要件の範囲 THE Claude SHALL LiDAR なし機種の実機確認を足さない（2026-12-06 の決定）

### Requirement 9: ストアの文・画像・年齢区分
**Objective:** ストアのページを見た人として、何をするゲームかを 1 画面で分かりたい。

#### Acceptance Criteria
1. WHEN Claude がストアの文（名前・サブタイトル・説明・キーワード）を書く THEN 文 SHALL 日本語で、元になった有名ゲームやほかのアプリの名前・用語を 1 つも含まない
2. WHEN Claude がスクリーンショットの案を出す THEN 案 SHALL 実際の画面だけを使い、家の中が写る点の扱い（写す範囲・インクだけの画像を使うか）をオーナーが選べる形にする
3. WHEN 年齢区分の質問に答える THEN 答え SHALL アプリの中身と一致し、銃の形のものを画面に出していないことを根拠にする
4. WHEN Claude がストアの必須の項目と画像の大きさを書く THEN Claude SHALL 書く前に Apple の今のページを読み、読めなかった項目を未確認と書く
5. WHERE この要件の範囲 THE Claude SHALL App Store Connect への入力と申請のボタンを、オーナーの許可なしに行わない

### Requirement 10: 外に出す前のリポジトリの手入れ
**Objective:** 公開リポジトリの持ち主として、端末の ID を外に出したくない。

#### Acceptance Criteria
1. WHEN `make device-install` か `make device-log` を実行した THEN Makefile SHALL 端末の ID を未追跡のファイルから読む
2. IF そのファイルが無い、または空 THEN Makefile SHALL ファイルの作り方を出して止まる
3. WHEN この要件を終えた THEN git に入るファイル SHALL 端末の ID を 1 つも含まない（`grep` で確かめる）
4. WHEN ブランチを初めて push する前 THEN Claude SHALL 最初のコミットに残る ID を履歴から消すかどうかを、選択式でオーナーに聞く
5. WHERE この要件の範囲 THE Claude SHALL push・merge・履歴の書き換えを、オーナーの許可なしに行わない

### Requirement 11: 試作で確かめる（インクだけの静止画・早回し動画）
**Objective:** オーナーとして、見せたくなる出口を強める 2 案が作れるのかを、小さく確かめたい。

#### Acceptance Criteria
1. WHEN 試作を始める THEN Claude SHALL 時間枠を 60 分とし、最初の 15 分でインクだけの静止画を試す
2. WHEN インクだけの静止画を撮った THEN 画像 SHALL カメラ映像を含まず、撮った後に画面がカメラ映像へ戻る
3. WHEN 早回し動画を試す THEN 試作 SHALL 録画していることを画面に出し、利用者の同意を得る形にする
4. WHEN 試作の実機ログを判定する THEN go の線 SHALL 平均 50fps 以上・メモリの増えが 100MB 以内とする
5. IF 60 分を超えた、または go の線を外れた THEN Claude SHALL no-go と記録し、v1.0 の範囲に入れない
6. WHEN 試作が終わった THEN Claude SHALL 事実・未確認・判定を分けて `.kiro/specs/store-release-prep/` に残し、v1.0 に入れるかを選択式でオーナーに聞く
7. WHERE 試作のコード THE コード SHALL オーナーが入れると決めるまで、製品のビルドに入らない

### Requirement 12: 範囲を守り、良くなったかを測る
**Objective:** オーナーとして、申請の前に範囲が広がらないようにしたい。前回の構想は、遊べる前に範囲が広がって止まったから。

#### Acceptance Criteria
1. WHERE この spec の範囲 THE Claude SHALL 対戦・LiDAR モード・広告・Game Center（ほかの人と競うランキング）・英語・始まりと終わりの演出・遊び方の説明を足さない（2026-12-19 書き換え: 「ランキング」を外していたが、オーナーが issue 3 で「端末の中の記録一覧は v1 に入れる・Game Center は入れない」と決めた。記録一覧は要件 13）
2. IF 範囲の外の作業が必要に見えた THEN Claude SHALL 作らずに、理由と一緒にオーナーへ選択式で聞く
3. WHEN 申請の準備が整った THEN オーナー SHALL 3 人に説明なしで渡し、遊び切った人・自分からもう一回を押した人・自分から誰かに送った人を数える
4. WHEN Claude がオーナーに実機の確認を頼む THEN 頼み SHALL スマホで答えられる 1 枚にまとめ、頼んだ日と判定が出た日を記録する
5. WHEN 記録や報告に状態を書く THEN Claude SHALL done / in-progress / validating / idea の 4 つだけを使い、実機で通していないものを done と書かない

### Requirement 13: 端末の中の記録一覧（2026-12-19 に足した・細部は未承認）
**Objective:** 家族で 1 台を回して遊ぶ人として、前に遊んだ回を振り返り、上の回と比べたい。1 回ごとの自己ベストだけでは「この前より伸びたか」「家族の誰の回が上か」が見えないから（オーナーの声「振り返ったり競うために」、issue 3 の決定 C）。

範囲はオーナーが issue 3 で決めた（端末の中の記録一覧を入れる・Game Center は入れない）。件数の上限・同じ面積の並び・文言などの細部は Claude が決めたもので、オーナーの承認はまだ。

#### Acceptance Criteria
1. WHEN 1 ラウンドが終わった THEN RoomPaint アプリ SHALL 日時と面積（m²）を 1 件、端末の中（UserDefaults）にだけ残す。畳の数は面積から出す（1 畳 = 1.62 m²、要件 6 と同じ換算）
2. WHEN 残した回が 50 件を超えた THEN RoomPaint アプリ SHALL 面積の上位 10 件に入らない回のうち、いちばん古い回を消す（自己ベストの回は消えない）
3. WHEN タイトル画面の「きろく」を押した THEN RoomPaint アプリ SHALL 「ランキング」（面積の大きい順・上位 10 件）と「さいきん」（遊んだ順の新しい方から・残っている全部）を切り替えて見せる
4. WHEN 同じ面積の回が 2 つ以上ある THEN ランキング SHALL 先に遊んだ回を上にする（自己ベストを「上回ったときだけ」更新する今の決まりと揃える）
5. WHEN 結果画面を出す AND 今回の回がランキングの 10 位以内 THEN RoomPaint アプリ SHALL 「きろく N い」を 1 行出す。11 位以下なら出さない
6. IF 残した記録が壊れていて読めない THEN RoomPaint アプリ SHALL 落ちずに記録を 0 件として扱い、自己ベストと遊んだ回数はそのまま残し、次の回から記録を残せる
7. WHEN 端末の時計が戻された THEN 「さいきん」の並び SHALL 遊んだ順のまま変わらない（日時は表示にだけ使う）
8. WHERE この要件の範囲 THE Claude SHALL 名前の入力・Game Center・端末の外への送信・共有画像への順位の書き込みを足さない（名前を入れるかは後でオーナーに聞く）
9. WHEN 記録一覧を足した THEN Claude SHALL プライバシーポリシーの「端末に保存するもの」を、動きと同じになるよう書き直す。端末の外に送らないので、App Store の「集めるデータ」は「なし」のまま
