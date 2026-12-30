[English](README.md)

# iostation

**`.env` ファイルから TestFlight まで、新しい iOS アプリを立ち上げる GitHub テンプレートです。**

正しい Bundle ID・チーム・手動署名を設定した Xcode プロジェクトを生成し、証明書は自分の [fastlane match](https://docs.fastlane.tools/actions/match/) リポジトリに暗号化して保管し、タグを打ったコミットを GitHub Actions で TestFlight に送ります。生成物はすべてリポジトリ内の普通のファイルです。

> **状態: 1.0 未満で、リリースはまだありません。** スクリプトにはオフラインのテストがあり、生成したプロジェクトは iOS シミュレーター向けに署名なしでビルドできます。署名、Secrets の登録、TestFlight へのアップロードは自動テストの対象**外**です。Windows 用スクリプトは最後の変更後に実行していません。

この日本語版は、生成の仕組みができるまで手作業で英語版に合わせています。食い違う場合は[英語版](README.md)が正です。

## 仕組み

```mermaid
flowchart LR
    env[".env.platform<br>.env.app<br>.env.local"] --> boot["bootstrap.sh"]
    boot --> app["apps/ios<br>Xcode プロジェクト"]
    boot --> fl["fastlane 設定"]
    boot --> match[("署名リポジトリ<br>(match・暗号化)")]
    boot --> secrets["GitHub Secrets"]
    tag["git tag v*"] --> actions["ios-deploy.yml"]
    app --> actions
    fl --> actions
    match --> actions
    secrets --> actions
    actions --> tf["TestFlight"]
```

## 特徴

- 指定した値から Xcode プロジェクト（iPhone / iPad、SwiftUI）を生成。最初のビルドから手動署名
- 指定がなければ、署名リポジトリ・SSH デプロイキー・`MATCH_PASSWORD` を作る初期化ウィザード
- 証明書は fastlane match で管理。自動で失効・ローテーションすることはない
- `main` への push と PR で、署名なしのビルドを行う CI
- バージョンタグから TestFlight へ配布
- 3 層の設定。組織の秘密情報は使い回し、アプリの識別情報はコミットする
- プロダクトコード（`apps/`）とリリース基盤（`release/`）の分離

## クイックスタート

### 前提

| ツール | 最低 | 入手 |
|---|---|---|
| macOS と Xcode | 15 | Mac App Store |
| Ruby と Bundler | 3.2 | `rbenv install 3.3.0`、`gem install bundler` |
| fastlane | 任意 | `gem install fastlane`（`doctor.sh` は `PATH` 上を確認する） |
| GitHub CLI（ログイン済み） | 任意 | [cli.github.com](https://cli.github.com/)、`gh auth login` |
| envsubst | 任意 | `brew install gettext` |
| Git、OpenSSL、Python 3 | 任意 | Xcode Command Line Tools など |

有料の Apple Developer Program への登録も必要です。

### 1. App Store Connect の準備

ここは自動化できません。

1. **ユーザとアクセス → 統合 → App Store Connect API → チームキー** で **Admin** ロールのキーを作り、`AuthKey_XXXXXXXXXX.p8` をダウンロードする。
2. **Key ID** と **Issuer ID** を控える。
3. **Team ID**（Membership ページ）を控える。
4. Developer Portal で Explicit の Bundle ID を登録する。
5. App Store Connect でその Bundle ID のアプリを作る。

### 2. リポジトリを作る

GitHub で **Use this template** を選んで clone し、アプリの情報を書きます。

```bash
cp .env.app.example .env.app
```

少なくとも `APP_NAME`（英数字と `_`）と `APP_DISPLAY_NAME` を入れてください。この 2 つはウィザードが質問しません。

### 3. 初期化

```bash
./release/ios/bootstrap/doctor.sh
./release/ios/bootstrap/bootstrap.sh --init
```

ウィザードは、どの `.env` にも無い値を質問し、Bundle ID を確認して、回答を `.env.local` に保存します（Bundle ID は `.env.app`）。続いて bootstrap が次を行います。

1. Xcode プロジェクトを生成する（あればそのまま）
2. gem を入れ、`Fastfile` / `Appfile` / `Matchfile` を生成する
3. fastlane match で証明書とプロファイルを作る
4. GitHub Secrets を登録する（既存はスキップ。`--force-secrets` で上書き）

### 4. コミットして配布

```bash
git add .env.app apps/ios/ release/ios/platform/fastlane/
git commit -m "chore: initialize release infrastructure"
git push origin main

git tag v1.0.0
git push origin v1.0.0
```

`main` への push で動くのは CI だけです。TestFlight への配布は **タグ**（`v*` か `ios/v*`）、または `ios-deploy.yml` の手動実行で行います。

`APPLE_ID` を設定すると、生成される `Appfile` に書き込まれます。そのアドレスをコミットしてよいか確認してください。

### 2 つ目のアプリ、2 台目のマシン

- **同じ組織の別アプリ:** `bootstrap.sh --init` の前に `.env.platform`（Team ID、署名リポジトリ、パスワード）を新しいリポジトリにコピーする。署名リポジトリとパスワードは再利用される。
- **同じアプリを別のマシンで:** `MATCH_GIT_URL` と元の `MATCH_PASSWORD` を指定する。パスワードは署名リポジトリから復元できないので、パスワードマネージャーに保管する。

## 設定

後のファイルが前のファイルを上書きします。

| ファイル | 中身 | git |
|---|---|---|
| `.env.platform` | 組織の値と秘密情報 | 入れない |
| `.env.app` | アプリの識別情報（秘密情報なし。CI が読む） | 入れる |
| `.env.local` | 開発者の上書きとウィザードの回答 | 入れない |

各行は引用符なしの `KEY=VALUE` です。`_PATH` で終わる変数は先頭の `~/` を展開します。

| 変数 | 必須 | 説明 |
|---|---|---|
| `APP_NAME` | はい | Xcode のプロジェクト・ターゲット・スキーム・Swift の型名 |
| `APP_DISPLAY_NAME` | はい | ホーム画面の表示名 |
| `APP_BUNDLE_ID` | はい | 逆ドメイン形式（例: `com.example.myapp`） |
| `APPLE_TEAM_ID` | はい | 10 文字の Team ID |
| `MATCH_GIT_URL` | はい | 署名リポジトリ（例: `git@github.com:example/signing.git`） |
| `MATCH_PASSWORD` | はい | match の暗号化パスフレーズ |
| `ASC_KEY_ID`、`ASC_ISSUER_ID`、`ASC_KEY_PATH` | Secrets とアップロードに必要 | App Store Connect API キー |
| `MATCH_GIT_PRIVATE_KEY_PATH` | CI に必要 | 署名リポジトリ用の SSH 鍵 |
| `MATCH_TYPE` | いいえ（`appstore`） | match の署名タイプ |
| `APPLE_ID` | いいえ | fastlane が使う Apple ID |

全変数は [`release/ios/config/env.schema.json`](release/ios/config/env.schema.json) にあります。bootstrap は必須変数の有無を確認しますが、形式は検証しません。

## CI と配布

| ワークフロー | 起動 | 内容 |
|---|---|---|
| `ios-ci.yml` | iOS 関連を変更した `main` への push / PR、手動 | 署名なしのシミュレータービルド。スキームにテストターゲットがあればテスト（生成直後は無い）。`.env.app` に `APP_NAME` が入るまで skip |
| `ios-deploy.yml` | タグ `v*` / `ios/v*`、手動 | match（readonly）、ビルド番号 `GITHUB_RUN_NUMBER + 1000`、署名ビルド、TestFlight アップロード |

配布で使う Secrets: `MATCH_GIT_URL`、`MATCH_PASSWORD`、`MATCH_GIT_PRIVATE_KEY`、`APPLE_TEAM_ID`、`ASC_KEY_ID`、`ASC_ISSUER_ID`、`ASC_KEY_CONTENT`（`.p8` の base64）。bootstrap は `APP_BUNDLE_ID` も登録します。

## コマンド

| コマンド | 効果 |
|---|---|
| `release/ios/bootstrap/doctor.sh` | ツールの確認。何もインストールしない |
| `release/ios/bootstrap/bootstrap.sh` | 設定を検証し、無いプロジェクトと fastlane 設定を生成し、無い gem を入れ、Secrets を確認し、match を readonly で同期。ウィザードは出ず、証明書も作らない |
| `release/ios/bootstrap/bootstrap.sh --init` | 初回セットアップ（対話） |
| `release/ios/scripts/deploy.sh [beta\|release\|test]` | fastlane の lane を手元で実行。省略時のビルド番号は日時由来で、後の CI の番号より大きくなることがある。併用するなら `--run-number` を指定 |
| `release/ios/tests/test.sh` | リリーススクリプトのオフラインテスト |

Windows では `release\ios\bootstrap\bootstrap.ps1 -Init` で `.env` から GitHub Secrets を登録できます。`MATCH_GIT_PRIVATE_KEY` は登録しません。iOS のビルドには macOS が必要です。

## ディレクトリ構成

```
apps/ios/                 プロダクトコード（生成後は自由に編集）
release/ios/
  bootstrap/              doctor と bootstrap
  scripts/                プロジェクト生成、match、Secrets、deploy
  platform/templates/     fastlane と Xcode のテンプレート（直すのはここ）
  platform/fastlane/      生成された fastlane 設定
  config/env.schema.json  設定の一覧
  policies/               署名とリリースのポリシー
  tests/                  オフラインテスト
.github/workflows/        ios-ci.yml、ios-deploy.yml
docs/                     ドキュメント（Obsidian の Vault）と仕様（docs/openspec）
openspec -> docs/openspec
```

シンボリックリンクが使えない Windows では `docs/openspec/` を直接使ってください。

## 更新と離脱

テンプレートから作ったリポジトリは、テンプレートと履歴を共有しません。新しい版を取り込むには、`release/` と `.github/workflows/ios-*.yml` を上書きし、`release/ios/platform/fastlane/` の生成ファイルを削除して `bootstrap.sh` を実行します。先に [CHANGELOG.md](CHANGELOG.md) を読んでください。

書き出し（export）は不要です。Xcode プロジェクト、fastlane 設定、ワークフローは普通のファイルで、証明書は match の標準形式で自分のリポジトリにあります。やめるときは `release/` とワークフローを削除します。

## バージョンとロードマップ

[セマンティックバージョニング](https://semver.org/lang/ja/)に従います。既存のリポジトリ側で対応が必要な変更（変数・Secret・スクリプト・オプションの改名や削除、ディレクトリの移動）は**メジャー**です。

未実装: `ios-release` の仕様、設定値の形式検証、ウィザードでのアプリ名の質問、`README.ja.md` の自動生成、iOS 以外のプラットフォーム。

## ドキュメント

- [設計原則](docs/design-principles.md)（英語）
- [ドキュメントのホーム](docs/00_ホーム/ホーム.md)
- [署名ポリシー](release/ios/policies/signing-policy.md)と[リリースポリシー](release/ios/policies/release-policy.md)。リリースポリシーの起動条件の表はまだワークフローと一致していません。実際に動くのは上の表です。

## コントリビュート

[CONTRIBUTING.md](CONTRIBUTING.md) を参照してください。

## セキュリティ

[SECURITY.md](SECURITY.md) を参照してください。

## ライセンス

[MIT](LICENSE)。Apple、Xcode、TestFlight、App Store は Apple Inc. の商標です。fastlane と GitHub はそれぞれの権利者の商標です。iostation はいずれとも提携・推奨の関係にありません。
