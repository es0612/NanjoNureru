#!/bin/bash
# このリポ専用の Simulator「RoomPaint Smoke」の ID を出す。なければ作って起動する。
# ほかの作業の Simulator と取り合わないため（2026-12-06、共有の Simulator が途中で止まり起動確認が落ちた）。
set -eu
NAME="RoomPaint Smoke"
ID=$(xcrun simctl list devices available | grep "$NAME (" | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/' || true)
if [ -z "$ID" ]; then
  ID=$(xcrun simctl create "$NAME" com.apple.CoreSimulator.SimDeviceType.iPhone-17)
fi
xcrun simctl boot "$ID" 2>/dev/null || true
echo "$ID"
