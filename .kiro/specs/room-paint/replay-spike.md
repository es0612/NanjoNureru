# Task 0: ARKit の録画を再生して、人が歩かずに測れるか

- 日付: 2026-12-06（14:40〜15:06、時間枠 60 分の内）
- 判定: **no-go**。実機の確認は、今までどおりオーナーが遊ぶ方式で行う。

## 事実
- 録画: オーナーが iPhone の Reality Composer で 74 秒の AR セッションを録画し、AirDrop で受け取った（`AR Session 1.mov`、742MB、1440×1920）。
- 再生の設定は、Xcode のスキームの Run の設定だけにある（Apple のドキュメント「Recording and replaying AR session data」）。`xcodebuild` には対応する設定が見つからなかった。
- Xcode 26.6 の中の文字列から、スキームの属性 `allowDeviceSensorReplayData = "YES"` と要素 `<DeviceSensorReplayFileReference identifier = "<絶対パス>">` を確かめた。手で書いたスキームを Xcode は読み込み、自分の書式で保存し直した（設定は消えなかった）。
- Xcode の AppleScript には `run` 命令があり、`open`・実行先の選択・`run` まで Claude の操作で送れた。
- **`run` を送ってから 5 秒以内に Xcode のプロセスが消えた。2 回とも同じ**（pid 25475 → 消滅、26491 → 消滅）。`~/Library/Logs/DiagnosticReports` に Xcode のクラッシュログは残っていない。
- 試作アプリのログ（端末の `Documents/spike-log.txt`）は 19 行で、`mesh=1`（起動の合図 `planeOnly` が効いていない）。いつの起動のものかは特定できなかった。

## 未確認
- Xcode が消えた原因が、再生の設定なのか、AppleScript の `run` そのものなのか（再生なしの `run` は試していない）。
- Xcode の画面から人が手で Run した場合に、再生が動くか。

## 判断
- 「Claude の操作だけで 2 回再生できる」が満たせないので no-go。
- 再挑戦するなら、先に「再生なしの AppleScript `run`」で切り分ける。Xcode の新しい版が出たときに 1 回だけ試す価値はある。
- 試作の `autoFire`（平面が見つかったら撃ち続ける）は、Task 5 の Debug ビルドには入れない（go の条件だったため）。
