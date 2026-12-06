.PHONY: generate test-core build sim-smoke device-install device-log

PROJECT = -project RoomPaint.xcodeproj -scheme RoomPaint
DEVICE ?=
DEVICE_DD = build/device

# Xcode プロジェクトを project.yml から作る
generate:
	xcodegen generate

# ロジック（PaintCore）のテストを Mac で走らせる
test-core:
	swift test --package-path Packages/PaintCore

# 実機向けにビルドする（端末は不要）
build: generate
	xcodebuild $(PROJECT) -destination 'generic/platform=iOS' -derivedDataPath $(DEVICE_DD) -allowProvisioningUpdates build

# 実機に渡す前に毎回: Simulator で起動して 10 秒生きているか
sim-smoke: generate
	./scripts/sim-smoke.sh

# ペアリング済みの iPhone に入れる
device-install: build
	xcrun devicectl device install app --device $(DEVICE) $(DEVICE_DD)/Build/Products/Debug-iphoneos/RoomPaint.app

# ロック解除を待って起動し、ログを build/device.log に残す（裏で走らせる）
device-log:
	~/.claude/skills/ios-device-check/console-capture.sh $(DEVICE) com.asapapalab.RoomPaint build/device.log $(ARGS)
