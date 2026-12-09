# AGENTS.md

Repository guidance for automated agents working in `homebrew-tap`.

## Commands

- `ruby tests/verify_test.rb` — run guardrail test suite (positive controls and refusal vectors)
- `ruby scripts/verify.rb` — run static guardrails (Ruby syntax, HTTPS + SHA-256, LF, <=500 lines, zero emoji) and `brew style`
- `ruby scripts/verify.rb --no-brew` — run static guardrails without invoking `brew`

## Non-Negotiable Invariants

1. Every Formula and Cask download `url` and `homepage` must use `https://` and include a verified 64-hex `sha256`.
2. Every Formula must include a deterministic `test do` block and pass `brew style` and `brew audit --strict`.
3. Never use deprecated `Formula["..."].opt_*` helpers (use `formula_opt_bin(...)` / `formula_opt_prefix(...)`) or redundant `version` declarations already scanned from the URL.
4. Zero third-party gem/runtime dependencies in `scripts/` and `tests/`.
5. Keep every source/script/formula/workflow file `<= 500` lines, LF-only, and free of pictographic emoji.
6. Formulae synced by upstream release pipelines (such as `Formula/agy-switch.rb`) must stay synchronized with their upstream source of truth; fix generator/template changes upstream first.
