# ifelseboyxx Homebrew Tap

[![CI](https://github.com/ifelseboyxx/homebrew-tap/actions/workflows/ci.yml/badge.svg)](https://github.com/ifelseboyxx/homebrew-tap/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

[English](README.md) · [简体中文](README.zh-CN.md)

[@ifelseboyxx](https://github.com/ifelseboyxx) 维护的官方 Homebrew 软件源（Tap），统一收录个人开源 CLI 与桌面端工具。

## 安装方式

使用一行全限定命令即可安装（会自动拉取 `ifelseboyxx/tap`，并在 Homebrew `6.0.3+` / `7+` 中自动按单包粒度授权信任，无需额外执行 `brew tap` 或 `brew trust`；若本机 Homebrew 版本更旧，请先执行 `brew update`）：

```bash
brew install ifelseboyxx/tap/agy-switch
brew install ifelseboyxx/tap/gpt-switch
```

升级与卸载：

```bash
brew upgrade agy-switch
brew uninstall agy-switch
brew upgrade gpt-switch
brew uninstall gpt-switch
```

## 已收录软件（Formulae）

| 名称 | 安装命令 | 上游仓库 | 说明 |
| :--- | :--- | :--- | :--- |
| `agy-switch` | `brew install ifelseboyxx/tap/agy-switch` | [ifelseboyxx/agy-switch](https://github.com/ifelseboyxx/agy-switch) | 零联网、基于系统钥匙串的 Google Antigravity 多账号切换器 |
| `gpt-switch` | `brew install ifelseboyxx/tap/gpt-switch` | [ifelseboyxx/gpt-switch](https://github.com/ifelseboyxx/gpt-switch) | 基于系统密钥库的 OpenAI Codex CLI 多账号切换器，零网络请求 |

## 本地校验

```bash
ruby tests/verify_test.rb
ruby scripts/verify.rb
```

- `scripts/verify.rb` 负责校验 Ruby 语法、仅限 HTTPS 下载地址、64 位 SHA-256 校验值、`test do` 测试块、LF 换行、单文件 500 行上限、零 pictographic emoji，并在本机有 Homebrew 时运行 `brew style`。
- `.github/workflows/ci.yml` 在 `macos-latest` 与 `ubuntu-latest` 双平台执行静态守卫、`brew style`、`brew audit --strict` 以及真实 `brew install` + `brew test` 端到端验证。

## 维护说明

- 已接入上游自动发版同步的 Formula（如 `Formula/agy-switch.rb`）会在上游发布最新稳定版时，通过 GitHub Contents API 自动同步更新，无需手动复制。
- 推荐 `main` 分支 Ruleset：开启 **Restrict deletions** 与 **Block force pushes**，同时保持上游 `HOMEBREW_TAP_TOKEN`（仅授予本仓库 `Contents: Read and write`）可正常推送 Formula 更新。
