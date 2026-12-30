## ADDED Requirements

### Requirement: Project generation from settings
bootstrap は SHALL `.env` の値から Xcode プロジェクト（手動署名、アプリアイコンを含む）を生成し、`apps/ios/` にプロジェクトがすでにあれば MUST NOT 上書きする。

#### Scenario: First generation
- **WHEN** 必須の値がそろった状態で `create_project.sh` を実行する
- **THEN** `apps/ios/<APP_NAME>.xcodeproj` が、指定した Bundle ID・Team ID・表示名で生成される

### Requirement: Layered settings
設定は SHALL `.env.platform`、`.env.app`、`.env.local` の順に読み込み、後のファイルを優先する。

#### Scenario: Developer override
- **WHEN** 同じ変数が `.env.app` と `.env.local` にある
- **THEN** `.env.local` の値が使われる

### Requirement: Interaction only at initialization
対話は SHALL `bootstrap.sh --init` だけで行う。ウィザードは設定ファイルに無い値と Bundle ID の確認だけを質問し、回答を保存する。`APP_NAME` か `APP_DISPLAY_NAME` が無ければ、外部の状態を変える前に MUST 失敗する。

#### Scenario: Reusing organization settings
- **WHEN** `.env.platform` に `MATCH_GIT_URL` と `MATCH_PASSWORD` がある状態で `--init` を実行する
- **THEN** 署名リポジトリとパスワードは新しく作られない

### Requirement: Certificate safety
基盤は証明書の失効・削除・ローテーションを MUST NOT 自動で行う。CI と通常モードの match は SHALL readonly にする。

#### Scenario: Deployment run
- **WHEN** `ios-deploy.yml` が実行される
- **THEN** match は readonly で実行される

### Requirement: Tag-driven deployment
TestFlight への配布は SHALL `v*` / `ios/v*` タグの push か、手動実行で始まる。ブランチへの push では MUST NOT 配布する。

#### Scenario: Push to main
- **WHEN** main に push する
- **THEN** 配布は実行されない

### Requirement: No lock-in
生成物は SHALL 利用者のリポジトリ内の標準的な Xcode / fastlane / GitHub Actions のファイルと、利用者が所有する match リポジトリだけにする。

#### Scenario: Leaving the platform
- **WHEN** 利用者が `release/` とワークフローを削除する
- **THEN** Xcode プロジェクトはそのまま開け、証明書は利用者の署名リポジトリに残る
