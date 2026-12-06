#!/bin/bash
# Simulator に入れて、合図なしと forceGame の 2 回起動し、10 秒後も生きているかを見る。
set -u
BUNDLE=com.asapapalab.RoomPaint
DD=${DERIVED_DATA:-build/sim}
SIM=$(xcrun simctl list devices available -j | python3 -I -c '
import json,sys
d=json.load(sys.stdin)["devices"]
c=[x for k,v in d.items() if "iOS" in k for x in v if x["name"].startswith("iPhone")]
b=[x for x in c if x["state"]=="Booted"]
print((b or c)[0]["udid"])')
xcrun simctl boot "$SIM" 2>/dev/null
xcodebuild -project RoomPaint.xcodeproj -scheme RoomPaint -destination "id=$SIM" -derivedDataPath "$DD" build -quiet || { echo "SMOKE FAIL: build"; exit 1; }
xcrun simctl install "$SIM" "$DD/Build/Products/Debug-iphonesimulator/RoomPaint.app" || { echo "SMOKE FAIL: install"; exit 1; }
for ARGS in "" "forceGame"; do
  xcrun simctl terminate "$SIM" "$BUNDLE" 2>/dev/null
  xcrun simctl launch "$SIM" "$BUNDLE" $ARGS >/dev/null || { echo "SMOKE FAIL: launch [$ARGS]"; exit 1; }
  sleep 10
  if xcrun simctl spawn "$SIM" launchctl list | grep -q "$BUNDLE"; then
    echo "SMOKE OK [${ARGS:-default}]"
  else
    echo "SMOKE FAIL: not running after 10s [${ARGS:-default}]"; exit 1
  fi
done
xcrun simctl terminate "$SIM" "$BUNDLE" 2>/dev/null
echo "SMOKE OK"
