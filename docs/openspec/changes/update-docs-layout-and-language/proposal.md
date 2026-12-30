# Proposal: update-docs-layout-and-language

## Why
組織の開発思想（2026-12 時点）と、現在の `repo-layout` が次の 3 点で食い違う。
- Vault の標準配置は `docs/vault/`、仕様はリポジトリ直下の実ディレクトリ `openspec/`。
- 公開リポジトリは、ドキュメントと仕様も英語を基本とする。
- `README.ja.md` は英語版から自動生成し、手で直さない。

## What Changes
- **BREAKING** `docs/openspec/` を直下の `openspec/` に戻し（シンボリックリンクは廃止）、Vault を `docs/vault/` に移す。
- **BREAKING** Vault のフォルダー名・ノート、spec、AGENTS.md、`openspec/config.yaml` の記述言語を英語にする。
- 翻訳スクリプト（オフラインの無料ツール）を `scripts/` に置き、README.md の変更時に GitHub Actions が `README.ja.md` を生成してコミットする。

## 合意してほしい点
- AGENTS.md の「docs と openspec は日本語でよい」を撤回してよいか。
- 派生リポジトリ側にも同じ移行を求めるか。
- Actions にコミット権限（`contents: write`）を与えてよいか。

## 移行手順
派生リポジトリ: `rm openspec && git mv docs/openspec openspec`、続けて `docs/` の番号付きフォルダーを `docs/vault/` に `git mv` する。

## Impact
- プラットフォーム: shared
- Spec: `repo-layout`
- CI/CD: ワークフローを 1 本追加
