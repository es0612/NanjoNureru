# Claude Code Spec-Driven Development

Kiro-style Spec Driven Development implementation using claude code slash commands, hooks and agents.

## Project Context

### Paths
- Steering: `.kiro/steering/`
- Specs: `.kiro/specs/`
- Commands: `.claude/commands/`

### Steering vs Specification

**Steering** (`.kiro/steering/`) - Guide AI with project-wide rules and context
**Specs** (`.kiro/specs/`) - Formalize development process for individual features

### Active Specifications
- `store-release-prep`: v1.0 を App Store に出せる状態にする申請準備（2026-12-13 開始）
- Check `.kiro/specs/` for active specifications
- Use `/kiro:spec-status [feature-name]` to check progress

## Development Guidelines
- Think in English, but generate responses in Japanese (思考は英語、回答の生成は日本語で行うように)
- 残りがないかを `grep` / `rg` で確かめるときは、パターンとパスを必ずクォートする。zsh では展開エラーで検索が空振りし、「残りなし」と読み違えやすい。0 件だったら、必ずある語で当たりが出ることを確かめてから結果を使う（2026-12-19）
- 保存データを足すときは、自己ベストなどの古い値だけがあり、新しい履歴は 0 件の端末を前提に設計し、その食い違いをテストに入れる。日時の分からない過去の回を作って補わない（2026-12-19）

## Workflow

### Phase 0: Steering (Optional)
`/kiro:steering` - Create/update steering documents
`/kiro:steering-custom` - Create custom steering for specialized contexts

Note: Optional for new features or small additions. You can proceed directly to spec-init.

### Phase 1: Specification Creation
1. `/kiro:spec-init [detailed description]` - Initialize spec with detailed project description
2. `/kiro:spec-requirements [feature]` - Generate requirements document
3. `/kiro:spec-design [feature]` - Interactive: "Have you reviewed requirements.md? [y/N]"
4. `/kiro:spec-tasks [feature]` - Interactive: Confirms both requirements and design review

### Phase 2: Progress Tracking
`/kiro:spec-status [feature]` - Check current progress and phases

## Development Rules
1. **Consider steering**: Run `/kiro:steering` before major development (optional for new features)
2. **Follow 3-phase approval workflow**: Requirements → Design → Tasks → Implementation
3. **Approval required**: Each phase requires human review (interactive prompt or manual)
4. **No skipping phases**: Design requires approved requirements; Tasks require approved design
5. **Update task status**: Mark tasks as completed when working on them
6. **Keep steering current**: Run `/kiro:steering` after significant changes
7. **Check spec compliance**: Use `/kiro:spec-status` to verify alignment

## Steering Configuration

### Current Steering Files
Managed by `/kiro:steering` command. Updates here reflect command changes.

### Active Steering Files
- `product.md`: Always included - Product context and business objectives
- `tech.md`: Always included - Technology stack and architectural decisions
- `structure.md`: Always included - File organization and code patterns

### Custom Steering Files
<!-- Added by /kiro:steering-custom command -->
<!-- Format:
- `filename.md`: Mode - Pattern(s) - Description
  Mode: Always|Conditional|Manual
  Pattern: File patterns for Conditional mode
-->

### Inclusion Modes
- **Always**: Loaded in every interaction (default)
- **Conditional**: Loaded for specific file patterns (e.g., "*.test.js")
- **Manual**: Reference with `@filename.md` syntax

## 実機の値を扱うロジックのテスト方針

- 実機のセンサー値（向き・位置・面積など）を受けて計算するロジックは、毎回ぴったり同じ入力だけでテストしない。向き・位置に揺れ（ノイズ）を入れた入力でも必ずテストする。揺れのない入力だけのテストは通っても、実機では重なりを取り除けず、面積が数倍に水増しされる不具合を見逃した（2026-12-06）。
- 実機ログに「明らかに現実離れした数字」（例: 置きっぱなしで 7 m² 超）が出ていたら、テストが通っていてもその場で原因を調べる。ログを見ても気づけなかったことが、最終レビューで初めて見つかった（2026-12-06）。合否の線は `make judge-log` に置く（`.kiro/steering/tech.md`）。

## 実機・計測・ストア画像の進め方

- 持ち主の iPhone で、頼まれていないのにアプリを起動・終了しない。記録は `make device-pull` のように、起動も終了もしない方法で取り出す。起動や入れ直しが要るときは先に持ち主に聞き、直前の記録の時刻で遊んでいないことも確かめる（2026-12-27 に、遊んでいる最中のアプリを終了させた）
- 原因の予想が 2 回外れたら、次の案を試さずに、確保や呼び出しそのものを記録する計測に切り替える。メモリ増えの原因は予想で 4 回外れ、Metal の大きな確保を 1 件ずつ記録したら 1 回で分かった（2026-12-27）
- 設定を「はっきり書く」だけの直しは、先に既定値が今の動きと違うことを公式の説明か実測で確かめる。同じなら何も変わらない（2026-12-27）
- 実機のログが途中で切れたら、遊び方や計測のせいにする前に、iPhone に残るクラッシュ・メモリ上限・低バッテリーの記録と、切れた時刻を突き合わせる。電池切れとメモリ上限の 2 つが混ざっていたことがある（2026-12-27）
- 新しいコードを確かめるときは、テストを全部流す前に実機向けのビルドを通す。コンパイルの誤りが早く分かる（2026-12-27）
- ストア画像は、合成する前に、見出しの文が言うもの（「床も、壁も」の床など）が素材の画面に写っているかを 1 枚ずつ確かめる。写っていなければ、文を変えるか撮り直すかを持ち主に選んでもらう（2026-12-30、7 枚のどれにも床がはっきり写っていなかった）
- 部屋の中が写る素材は、git・Web・公開ページに置かない。持ち主の Mac には Pillow が無いので、画像の合成と計測は Chrome（`store/screenshots/compose.mjs`）か `sips` で行う（2026-12-30）
