#!/bin/bash
# Simulator で、共有シートの「画像を保存」を 2 回続けて押し、写真に 2 枚増えたかを数える。
# 写真に足す許可は毎回取り消してから始める（1 回目に許可を聞かれる所から確かめるため）。
set -u
BUNDLE=com.asapapalab.RoomPaint
SIM=$(./scripts/sim-id.sh)
DCIM="$HOME/Library/Developer/CoreSimulator/Devices/$SIM/data/Media/DCIM"
count() { find "$DCIM" -type f 2>/dev/null | wc -l | tr -d ' '; }
xcrun simctl privacy "$SIM" reset photos-add "$BUNDLE" 2>/dev/null
BEFORE=$(count)
LOG=build/sim-share.log
mkdir -p build
xcodebuild test -project RoomPaint.xcodeproj -scheme RoomPaintUITests -destination "id=$SIM" \
  -derivedDataPath build/uitest > "$LOG" 2>&1
RC=$?
grep -E "\[UITEST\] round=[0-9] (alert|saved)" "$LOG" | sed -E 's/^.*\[UITEST\]/[UITEST]/' | sort -u
sleep 3
AFTER=$(count)
echo "写真の枚数: ${BEFORE} → ${AFTER}（テストの終了コード ${RC}。全文は ${LOG}）"
if [ "$RC" -eq 0 ] && [ $((AFTER - BEFORE)) -eq 2 ]; then
  echo "SHARE OK"
else
  echo "SHARE FAIL"; exit 1
fi
