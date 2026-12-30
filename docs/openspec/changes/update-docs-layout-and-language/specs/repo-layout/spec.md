## MODIFIED Requirements

### Requirement: Documentation layout
人間向けのドキュメントは SHALL `docs/vault/` に置き、仕様（OpenSpec）は SHALL リポジトリ直下の実ディレクトリ `openspec/` に置く。ドキュメントと仕様は SHALL 英語で書く。

#### Scenario: OpenSpec CLI from the repository root
- **WHEN** リポジトリ直下で `openspec list` を実行する
- **THEN** `openspec/changes/` にある change が一覧に出る

#### Scenario: Finding a feature's spec
- **WHEN** 開発者が Vault のホームのノートから読み始める
- **THEN** 機能の地図を通して、機能ごとの OpenSpec の change / spec とコードの場所にたどり着ける

#### Scenario: Recording an incident
- **WHEN** 開発中に再発しそうな問題が起きて解決する
- **THEN** ひな形を使って、事故の原因・対処・再発防止を Vault に書く

#### Scenario: New spec files are tracked
- **WHEN** macOS で `openspec/changes/<id>/specs/<capability>/spec.md` を新しく作る
- **THEN** そのファイルは `.gitignore` に無視されず、`git status` に出る

## ADDED Requirements

### Requirement: Generated Japanese README
`README.ja.md` は SHALL `README.md` からスクリプトで生成し、手で MUST NOT 編集する。

#### Scenario: README update
- **WHEN** `README.md` を変更して push する
- **THEN** `README.ja.md` が生成し直される
