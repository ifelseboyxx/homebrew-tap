# ifelseboyxx Homebrew Tap

[![CI](https://github.com/ifelseboyxx/homebrew-tap/actions/workflows/ci.yml/badge.svg)](https://github.com/ifelseboyxx/homebrew-tap/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

[English](README.md) · [简体中文](README.zh-CN.md)

Official Homebrew tap for tools published by [@ifelseboyxx](https://github.com/ifelseboyxx).

## Install

Install any formula with a single fully-qualified command (automatically taps `ifelseboyxx/tap` and grants per-formula trust on Homebrew `6.0.3+` / `7+`; run `brew update` first if you are on an older Homebrew):

```bash
brew install ifelseboyxx/tap/agy-switch
brew install ifelseboyxx/tap/gpt-switch
```

Upgrade or uninstall:

```bash
brew upgrade agy-switch
brew uninstall agy-switch
brew upgrade gpt-switch
brew uninstall gpt-switch
```

## Available Formulae

| Formula | Install Command | Upstream Repository | Description |
| :--- | :--- | :--- | :--- |
| `agy-switch` | `brew install ifelseboyxx/tap/agy-switch` | [ifelseboyxx/agy-switch](https://github.com/ifelseboyxx/agy-switch) | Zero-network, OS-keyring-backed multi-account switcher for Google Antigravity |
| `gpt-switch` | `brew install ifelseboyxx/tap/gpt-switch` | [ifelseboyxx/gpt-switch](https://github.com/ifelseboyxx/gpt-switch) | Zero-network, OS-keyring-backed multi-account switcher for OpenAI Codex CLI |

## Local Verification

```bash
ruby tests/verify_test.rb
ruby scripts/verify.rb
```

- `scripts/verify.rb` checks Ruby syntax, HTTPS-only URLs, 64-hex SHA-256 checksums, `test do` blocks, LF line endings, 500-line limits, zero pictographic emoji, and runs `brew style` when Homebrew is installed.
- `.github/workflows/ci.yml` runs the verifier, `brew style`, `brew audit --strict`, and end-to-end `brew install` + `brew test` on both `macos-latest` and `ubuntu-latest`.

## Maintainer Notes

- Formulae synced from upstream release workflows (such as `Formula/agy-switch.rb`) are updated automatically via the GitHub Contents API when a new highest stable release is published.
- Recommended `main` branch ruleset: enable **Restrict deletions** and **Block force pushes**; keep direct API writes allowed for the scoped fine-grained `HOMEBREW_TAP_TOKEN` (or configure bypass) so automated upstream releases can sync `Formula/*.rb` cleanly.
