.PHONY: generate test-core test-app build sim-smoke check-device device-install device-log judge-log

PROJECT = -project RoomPaint.xcodeproj -scheme RoomPaint
# 端末の ID は git に入れない。未追跡のファイル .device に 1 行で書く。
DEVICE ?= $(shell cat .device 2>/dev/null)
DEVICE_DD = build/device

# Xcode プロジェクトを project.yml から作る
generate:
	xcodegen generate

# ロジック（PaintCore）のテストを Mac で走らせる
test-core:
	swift test --package-path Packages/PaintCore

# アプリのテスト（このリポ専用の Simulator「RoomPaint Smoke」）
test-app: generate
	xcodebuild test $(PROJECT) -destination "id=$$(./scripts/sim-id.sh)" -derivedDataPath build/test

# 実機向けにビルドする（端末は不要）
build: generate
	xcodebuild $(PROJECT) -destination 'generic/platform=iOS' -derivedDataPath $(DEVICE_DD) -allowProvisioningUpdates build

# 実機に渡す前に毎回: Simulator で起動して 10 秒生きているか
sim-smoke: generate
	./scripts/sim-smoke.sh

# 端末の ID が無ければ、作り方を出して止まる
check-device:
	@if [ -z "$(DEVICE)" ]; then \
		echo "端末の ID がありません。次の 2 つで .device を作ってください（git には入りません）:"; \
		echo "  xcrun devicectl list devices        # Identifier の列を見る"; \
		echo "  echo <Identifier> > .device"; \
		exit 1; \
	fi

# ペアリング済みの iPhone に入れる
device-install: check-device build
	xcrun devicectl device install app --device $(DEVICE) $(DEVICE_DD)/Build/Products/Debug-iphoneos/RoomPaint.app

# ロック解除を待って起動し、ログを build/device.log に残す（裏で走らせる）
device-log: check-device
	~/.claude/skills/ios-device-check/console-capture.sh $(DEVICE) com.asapapalab.RoomPaint build/device.log $(ARGS)

# 実機のログを設計 §7 の物差しで判定する（置きっぱなしの自動連射なら FLAGS=--stationary）
judge-log:
	python3 -I -B scripts/test_judge_log.py
	python3 -I -B scripts/judge_log.py $(FLAGS) $(or $(LOG),build/device.log)
