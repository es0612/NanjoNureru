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
