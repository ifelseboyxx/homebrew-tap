# Coding Standards

Review-stage judgement standards for `ifelseboyxx/homebrew-tap` (complementing `ruby scripts/verify.rb` and CI).

## Supply-Chain & Formula Integrity

- **HTTPS and SHA-256 required**: Every `url` and `homepage` must use `https://`. Every Formula artifact must pin an exact 64-character lowercase hex `sha256`.
- **No unverified runtime downloads**: Never invoke `curl`, `wget`, or unverified remote scripts inside `def install` or `test do`.
- **No force kills**: Never invoke `SIGKILL`, `kill -9`, or `pkill -9` in formulae, casks, or scripts.
- **Deterministic tests**: Every Formula must provide a `test do` block that verifies the installed executable without mutating user state or accessing remote networks.

## Homebrew Style & Compatibility

- **Modern path helpers**: Use `formula_opt_bin("node")` (and sibling `formula_opt_*` helpers) instead of `Formula["node"].opt_bin` so `brew style` and `brew audit --strict` stay green.
- **No redundant version**: Omit explicit `version "..."` whenever Homebrew scans the exact version cleanly from `url`.
- **Least-privilege CI**: Pin GitHub Actions to full commit SHAs, set `persist-credentials: false`, declare minimal `permissions`, and set `timeout-minutes` on every job.

## Repository Hygiene

- **Positive controls on blocking tests**: Every refusal test in `tests/verify_test.rb` must pair with a passing baseline control fixture.
- **Zero pictographic emoji and LF line endings**: Enforced across all repository text files by `scripts/verify.rb`.
