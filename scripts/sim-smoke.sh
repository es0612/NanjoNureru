#!/bin/bash
# Simulator に入れて、合図なし・forceGame・noSplatsAfterFirstLap（計測用）で起動し、10 秒後も生きているかを見る。
# その後に autoFire・wallProbe・memDetail で起動し、ゲーム画面まで進んで計測の行が出るかを見る。
set -u
BUNDLE=com.asapapalab.RoomPaint
DD=${DERIVED_DATA:-build/sim}
SIM=$(./scripts/sim-id.sh)
xcodebuild -project RoomPaint.xcodeproj -scheme RoomPaint -destination "id=$SIM" -derivedDataPath "$DD" build -quiet || { echo "SMOKE FAIL: build"; exit 1; }
xcrun simctl install "$SIM" "$DD/Build/Products/Debug-iphonesimulator/RoomPaint.app" || { echo "SMOKE FAIL: install"; exit 1; }
for ARGS in "" "forceGame" "noSplatsAfterFirstLap"; do
  xcrun simctl terminate "$SIM" "$BUNDLE" 2>/dev/null
  xcrun simctl launch "$SIM" "$BUNDLE" $ARGS >/dev/null || { echo "SMOKE FAIL: launch [$ARGS]"; exit 1; }
  sleep 10
  if xcrun simctl spawn "$SIM" launchctl list | grep -q "$BUNDLE"; then
    echo "SMOKE OK [${ARGS:-default}]"
  else
    echo "SMOKE FAIL: not running after 10s [${ARGS:-default}]"; exit 1
  fi
done
# 実機の置きっぱなしの確認と同じ起動（autoFire だけ）で、タイトルで止まらず、計測の行が出るか。
# AR は Simulator で動かないので、撃つ所までは見られない。ゲーム画面まで進んだことだけを見る。
xcrun simctl terminate "$SIM" "$BUNDLE" 2>/dev/null
LOGS="$(xcrun simctl get_app_container "$SIM" "$BUNDLE" data)/Documents/rp-logs"
rm -f "$LOGS"/rp-*.log
xcrun simctl launch "$SIM" "$BUNDLE" autoFire >/dev/null || { echo "SMOKE FAIL: launch [autoFire]"; exit 1; }
sleep 10
if cat "$LOGS"/rp-*.log 2>/dev/null | grep -q "\[RP\] fps="; then
  echo "SMOKE OK [autoFire: 計測の行が出た]"
else
  echo "SMOKE FAIL: autoFire でゲーム画面まで進んでいない（計測の行が出ていない）"; exit 1
fi
# 作りものの壁の計測（wallProbe）も、タイトルで止まらず、最初の段の行が出るか。
xcrun simctl terminate "$SIM" "$BUNDLE" 2>/dev/null
rm -f "$LOGS"/rp-*.log
xcrun simctl launch "$SIM" "$BUNDLE" wallProbe >/dev/null || { echo "SMOKE FAIL: launch [wallProbe]"; exit 1; }
sleep 10
if cat "$LOGS"/rp-*.log 2>/dev/null | grep -q "\[RPW\] stage=0 "; then
  echo "SMOKE OK [wallProbe: 最初の段の行が出た]"
else
  echo "SMOKE FAIL: wallProbe の最初の段の行が出ていない"; exit 1
fi
# メモリの内訳つきの起動（memDetail）で、内訳の行が出て、読み取りスクリプトが読めるか。
xcrun simctl terminate "$SIM" "$BUNDLE" 2>/dev/null
rm -f "$LOGS"/rp-*.log
xcrun simctl launch "$SIM" "$BUNDLE" forceGame memDetail >/dev/null || { echo "SMOKE FAIL: launch [memDetail]"; exit 1; }
sleep 10
if cat "$LOGS"/rp-*.log 2>/dev/null | python3 -I -B scripts/mem_detail.py /dev/stdin >/dev/null; then
  echo "SMOKE OK [memDetail: 内訳の行が出て、読めた]"
else
  echo "SMOKE FAIL: memDetail の内訳の行が出ていない、または読めない"; exit 1
fi
xcrun simctl terminate "$SIM" "$BUNDLE" 2>/dev/null
echo "SMOKE OK"
