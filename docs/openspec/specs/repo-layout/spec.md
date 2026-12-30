# repo-layout Specification

## Purpose
複数プラットフォーム（iOS / Web / Android など）が同じリポジトリで並存できるように、ディレクトリ構成と依存方向を定める。

## Requirements

### Requirement: Platform-scoped product code
プロダクトコードは SHALL `apps/<platform>/` に置く。iOS アプリは `apps/ios/` に置く。

#### Scenario: iOS project generation
- **WHEN** `release/ios/scripts/create_project.sh` を `APP_NAME=MyApp` で実行する
- **THEN** `apps/ios/MyApp.xcodeproj` と `apps/ios/MyApp/` が生成される

### Requirement: Platform-scoped release infrastructure
リリース基盤は SHALL `release/<platform>/` に置く。基盤は `apps/` のコードに依存しては MUST NOT（環境変数を通してのみやり取りする）。

#### Scenario: Repo root resolution
- **WHEN** `release/ios/<dir>/` 配下のスクリプトを任意のカレントディレクトリから実行する
- **THEN** `REPO_ROOT` はリポジトリのルートになる

### Requirement: Platform-prefixed workflows
GitHub Actions のワークフローは SHALL `<platform>-<purpose>.yml` という名前にし、CI は `paths` フィルタで該当プラットフォームの変更があったときだけ動かす。

#### Scenario: Web-only change
- **WHEN** `apps/web/` だけを変更して main に push する
- **THEN** `ios-ci.yml` は実行されない

#### Scenario: iOS tagged deploy
- **WHEN** `v1.2.0` または `ios/v1.2.0` のタグを push する
- **THEN** `ios-deploy.yml` が実行される

### Requirement: Shared code location
プラットフォームをまたいで共有するコード・スキーマ・デザイントークンは SHALL `packages/` に置き、`apps/<platform>/` 同士が直接参照し合っては MUST NOT。

#### Scenario: Sharing an API schema
- **WHEN** iOS と Web が同じ API スキーマを使う
- **THEN** スキーマは `packages/` に置かれ、両方のアプリはそこを参照する

### Requirement: Documentation layout
人間向けのドキュメントは SHALL `docs/` の下の、番号付きのフォルダー（`00_ホーム` / `10_全体像` / `20_ドメイン知識` / `30_機能の地図` / `40_運用` / `50_事故と教訓` / `60_用語集` / `90_テンプレート`）に置く。仕様（OpenSpec）の実体は SHALL `docs/openspec/` に置き、リポジトリ直下の `openspec` は MUST `docs/openspec` へのシンボリックリンクにする。各フォルダーには入口として、フォルダー名から番号を除いた名前のノート（例: `10_全体像/全体像.md`）を置く。ノートどうしのリンクは Obsidian の `[[...]]` で書き、`docs/` は Obsidian の Vault として開けるようにする。

#### Scenario: OpenSpec CLI from the repository root
- **WHEN** リポジトリ直下で `openspec list` を実行する
- **THEN** `docs/openspec/changes/` にある change が一覧に出る

#### Scenario: Finding a feature's spec
- **WHEN** 開発者が `docs/00_ホーム/ホーム.md` から読み始める
- **THEN** `30_機能の地図` を通して、機能ごとの OpenSpec の change / spec とコードの場所にたどり着ける

#### Scenario: Recording an incident
- **WHEN** 開発中に再発しそうな問題が起きて解決する
- **THEN** `90_テンプレート` のひな形を使って、`50_事故と教訓` に原因・対処・再発防止を書く

#### Scenario: New spec files are tracked
- **WHEN** macOS で `openspec/changes/<id>/specs/<capability>/spec.md` を新しく作る
- **THEN** そのファイルは `.gitignore` に無視されず、`git status` に出る
