.PHONY: generate test-core test-app build sim-smoke sim-ui check-device device-install device-log device-pull judge-log replay-hits probe-log mem-log draw-log test-scripts check-pages

PROJECT = -project RoomPaint.xcodeproj -scheme RoomPaint
# 端末の ID は git に入れない。未追跡のファイル .device に 1 行で書く。
DEVICE ?= $(shell cat .device 2>/dev/null)
DEVICE_DD = build/device
# PROBE=1 で、ホーム画面から開くだけで計測（drawProbe・memDetail）が付くビルドにする
PROBE_FLAGS = $(if $(PROBE),SWIFT_ACTIVE_COMPILATION_CONDITIONS='DEBUG PLAY_PROBE')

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
	xcodebuild $(PROJECT) -destination 'generic/platform=iOS' -derivedDataPath $(DEVICE_DD) -allowProvisioningUpdates $(PROBE_FLAGS) build

# 実機に渡す前に毎回: Simulator で起動して 10 秒生きているか
sim-smoke: generate
	./scripts/sim-smoke.sh

# Simulator で画面を押して確かめる（2〜3 分）: 共有の「画像を保存」を 2 回・安全の一言が出る／消える／2 周目も出る
sim-ui: generate
	./scripts/sim-ui.sh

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

# 端末の中に残したログ（Documents/rp-logs/。Debug のビルドだけ）を build/rp-logs/ に取り出す
device-pull: check-device
	mkdir -p build/rp-logs
	@xcrun devicectl device copy from --device $(DEVICE) --domain-type appDataContainer \
		--domain-identifier com.asapapalab.RoomPaint --source Documents/rp-logs --destination build/rp-logs \
		|| { echo "取り出せませんでした。計測つきのビルド（Debug）を iPhone で 1 回も開いていないと、ログのフォルダがまだありません。"; \
		     echo "iPhone がつながっていて、ロックが解除されているかも確かめてください。"; exit 1; }
	@echo "新しい順に 3 本（判定は make judge-log LOG=<ファイル>）:"; ls -t build/rp-logs/*.log 2>/dev/null | head -3

# 実機のログを設計 §7 の物差しで判定する（置きっぱなしの自動連射なら FLAGS=--stationary）
judge-log:
	python3 -I -B scripts/test_judge_log.py
	python3 -I -B scripts/judge_log.py $(FLAGS) $(or $(LOG),build/device.log)

# 実機の着弾の記録（[RPH] の行。Debug のビルドだけ）を、今の数え方で Mac で数え直す。
# 数え方を変える前と後で同じログを流すと、同じ着弾で面積を比べられる
replay-hits:
	swift run --package-path Packages/PaintCore paint-replay $(or $(LOG),build/device.log)

# 作りものの壁の計測（make device-log ARGS="wallProbe"）のログを読み、どの段で重くなったかを出す。
probe-log:
	python3 -I -B scripts/test_wall_probe.py
	python3 -I -B scripts/wall_probe.py $(or $(LOG),build/device.log)

# メモリの内訳つきのログ（make device-log ARGS="memDetail"）を読み、増えた分が何のメモリかを出す。
mem-log:
	python3 -I -B scripts/test_mem_detail.py
	python3 -I -B scripts/mem_detail.py $(or $(LOG),build/device.log)

# 2 周目の「描き方の比べ」を読み、メモリが戻らない描き方を探す（make device-install PROBE=1 → 2 周遊ぶ → make device-pull）。
draw-log:
	python3 -I -B scripts/test_draw_probe.py
	python3 -I -B scripts/draw_probe.py $(or $(LOG),build/device.log)

# ログを読むスクリプトのテストを全部走らせる
test-scripts:
	@for t in scripts/test_*.py; do python3 -I -B $$t || exit 1; done

# 公開するページ（docs/）に、埋めていない空き（【連絡先】など）が残っていないか、
# 公開中の枝（origin/gh-pages）と同じ中身かを見る。違っていたら止まる（読むだけで、何も変えない）
check-pages:
	@if grep -n '【' docs/*.html; then echo "PAGES FAIL: 上の空きを埋めてから公開する"; exit 1; fi
	@if git rev-parse -q --verify origin/gh-pages >/dev/null; then \
		for f in index.html privacy-policy.html icon.png; do \
			git show origin/gh-pages:$$f | cmp -s - docs/$$f || { echo "PAGES FAIL: docs/$$f が、公開中の枝（origin/gh-pages）と違う。docs を直したら枝にもコピーする"; exit 1; }; \
		done; \
	fi
	@echo "PAGES OK"
