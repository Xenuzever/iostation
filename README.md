[日本語](README.ja.md)

# iostation

**A GitHub template that takes a new iOS app from `.env` files to TestFlight.**

iostation generates an Xcode project with the right bundle ID, team and manual signing, keeps certificates in your own encrypted [fastlane match](https://docs.fastlane.tools/actions/match/) repository, and ships tagged commits to TestFlight with GitHub Actions. Everything it produces is a plain file in your repository.

> **Status: pre-1.0, no releases yet.** The scripts have offline tests, and a generated project builds unsigned in the iOS Simulator. Signing, secret provisioning and TestFlight upload are **not** covered by automated tests. The Windows script has not been run since its last change.

## How it works

```mermaid
flowchart LR
    env[".env.platform<br>.env.app<br>.env.local"] --> boot["bootstrap.sh"]
    boot --> app["apps/ios<br>Xcode project"]
    boot --> fl["fastlane config"]
    boot --> match[("signing repo<br>(match, encrypted)")]
    boot --> secrets["GitHub Secrets"]
    tag["git tag v*"] --> actions["ios-deploy.yml"]
    app --> actions
    fl --> actions
    match --> actions
    secrets --> actions
    actions --> tf["TestFlight"]
```

## Features

- Xcode project (iPhone and iPad, SwiftUI) generated from your values, with manual signing from the first build
- An init wizard that creates the signing repository, SSH deploy key and `MATCH_PASSWORD` when you do not supply them
- Certificates through fastlane match; nothing revokes or rotates them automatically
- CI that builds without signing on pushes and pull requests to `main`
- Deployment to TestFlight from a version tag
- Three layers of configuration, so organisation secrets are shared and app identity is committed
- Product code (`apps/`) and release tooling (`release/`) kept apart

## Quick start

### Prerequisites

| Tool | Minimum | Install |
|------|---------|---------|
| macOS with Xcode | 15 | Mac App Store |
| Ruby and Bundler | 3.2 | `rbenv install 3.3.0`, `gem install bundler` |
| fastlane | any | `gem install fastlane` (`doctor.sh` looks for it on `PATH`) |
| GitHub CLI, signed in | any | [cli.github.com](https://cli.github.com/), then `gh auth login` |
| envsubst | any | `brew install gettext` |
| Git, OpenSSL, Python 3 | any | Xcode Command Line Tools or your package manager |

You also need a paid Apple Developer Program membership.

### 1. Prepare App Store Connect

These steps cannot be automated:

1. **Users and Access → Integrations → App Store Connect API → Team Keys**: create a key with the **Admin** role and download `AuthKey_XXXXXXXXXX.p8`.
2. Note the **Key ID** and **Issuer ID**.
3. Note your **Team ID** (Membership page).
4. In the Developer Portal, register an explicit Bundle ID.
5. In App Store Connect, create the app record for that Bundle ID.

### 2. Create your repository

Choose **Use this template** on GitHub, clone the result, then describe your app:

```bash
cp .env.app.example .env.app
```

Fill in at least `APP_NAME` (letters, digits and `_`) and `APP_DISPLAY_NAME`. The wizard does not ask for these two.

### 3. Initialise

```bash
./release/ios/bootstrap/doctor.sh
./release/ios/bootstrap/bootstrap.sh --init
```

The wizard asks for values that no `.env` file provides, asks you to confirm the Bundle ID, and stores the answers in `.env.local` (the Bundle ID goes to `.env.app`). Bootstrap then:

1. generates the Xcode project, or keeps the existing one
2. installs the gem bundle and generates `Fastfile`, `Appfile` and `Matchfile`
3. runs fastlane match to create certificates and profiles
4. sets GitHub Secrets, skipping those that already exist (`--force-secrets` overwrites them)

### 4. Commit and ship

```bash
git add .env.app apps/ios/ release/ios/platform/fastlane/
git commit -m "chore: initialize release infrastructure"
git push origin main

git tag v1.0.0
git push origin v1.0.0
```

Pushing to `main` runs CI only. The **tag** (`v*` or `ios/v*`), or a manual run of `ios-deploy.yml`, deploys to TestFlight.

If you set `APPLE_ID`, it is written into the generated `Appfile`. Check that you want that address committed.

### A second app, or a second machine

- **Another app in the same organisation:** copy `.env.platform` (team ID, signing repository, password) into the new repository before `bootstrap.sh --init`. The signing repository and password are reused.
- **Another machine for the same app:** provide `MATCH_GIT_URL` and the original `MATCH_PASSWORD`. The password cannot be recovered from the signing repository, so keep it in a password manager.

## Configuration

Later files override earlier ones:

| File | Holds | In git |
|------|-------|--------|
| `.env.platform` | Organisation values and secrets | no |
| `.env.app` | App identity, no secrets; CI reads it | yes |
| `.env.local` | Developer overrides and wizard answers | no |

Lines are `KEY=VALUE` with no quoting. A leading `~/` is expanded in variables ending in `_PATH`.

| Variable | Required | Description |
|----------|----------|-------------|
| `APP_NAME` | yes | Xcode project, target, scheme and Swift type name |
| `APP_DISPLAY_NAME` | yes | Name on the home screen |
| `APP_BUNDLE_ID` | yes | Reverse-DNS identifier, e.g. `com.example.myapp` |
| `APPLE_TEAM_ID` | yes | 10-character team ID |
| `MATCH_GIT_URL` | yes | Signing repository, e.g. `git@github.com:example/signing.git` |
| `MATCH_PASSWORD` | yes | Encryption passphrase for match |
| `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH` | for secrets and upload | App Store Connect API key |
| `MATCH_GIT_PRIVATE_KEY_PATH` | for CI | SSH key for the signing repository |
| `MATCH_TYPE` | no (`appstore`) | match signing type |
| `APPLE_ID` | no | Apple ID used by fastlane |

The full list is in [`release/ios/config/env.schema.json`](release/ios/config/env.schema.json). Bootstrap checks that required variables are present; it does not validate their format.

## CI and deployment

| Workflow | Runs on | Does |
|----------|---------|------|
| `ios-ci.yml` | push / pull request to `main` touching iOS files, or manually | Unsigned Simulator build; tests if the scheme has a test target (the generated project has none). Skipped until `.env.app` has `APP_NAME` |
| `ios-deploy.yml` | tag `v*` or `ios/v*`, or manually | match (read-only), build number `GITHUB_RUN_NUMBER + 1000`, signed build, TestFlight upload |

Secrets used by deployment: `MATCH_GIT_URL`, `MATCH_PASSWORD`, `MATCH_GIT_PRIVATE_KEY`, `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_CONTENT` (base64 of the `.p8`). Bootstrap also sets `APP_BUNDLE_ID`.

## Commands

| Command | Effect |
|---------|--------|
| `release/ios/bootstrap/doctor.sh` | Checks tools; installs nothing |
| `release/ios/bootstrap/bootstrap.sh` | Validates settings, creates a missing project and fastlane config, installs missing gems, checks secrets, syncs match read-only. No wizard, no new certificates |
| `release/ios/bootstrap/bootstrap.sh --init` | First-time setup (interactive) |
| `release/ios/scripts/deploy.sh [beta\|release\|test]` | Runs a fastlane lane locally. The default build number comes from the date and can exceed later CI numbers; pass `--run-number` if you mix both |
| `release/ios/tests/test.sh` | Offline tests for the release scripts |

On Windows, `release\ios\bootstrap\bootstrap.ps1 -Init` sets GitHub Secrets from your `.env` files. It does not set `MATCH_GIT_PRIVATE_KEY`, and iOS builds require macOS.

## Repository layout

```
apps/ios/                 product code (generated, then yours)
release/ios/
  bootstrap/              doctor and bootstrap entry points
  scripts/                project generation, match, secrets, deploy
  platform/templates/     fastlane and Xcode templates (edit these)
  platform/fastlane/      generated fastlane config
  config/env.schema.json  settings reference
  policies/               signing and release policy
  tests/                  offline tests
.github/workflows/        ios-ci.yml, ios-deploy.yml
docs/                     documentation (Obsidian vault) and specs (docs/openspec)
openspec -> docs/openspec
```

On Windows without symlink support, use `docs/openspec/` directly.

## Updating and leaving

A repository created from a template shares no history with it. To take a newer version, copy `release/` and `.github/workflows/ios-*.yml` over yours, then delete the generated files in `release/ios/platform/fastlane/` and run `bootstrap.sh`. Read [CHANGELOG.md](CHANGELOG.md) first.

There is nothing to export: the Xcode project, fastlane configuration and workflows are ordinary files, and your certificates are in your own repository in the standard match format. Delete `release/` and the workflows to stop using iostation.

## Versioning and roadmap

iostation follows [Semantic Versioning](https://semver.org/). A change is **major** if an existing repository must act to adopt it: a renamed or removed variable, secret, script or option, or a moved directory.

Not implemented yet: an `ios-release` specification, format validation of settings, prompts for the app name in the wizard, generated `README.ja.md`, and platforms other than iOS.

## Documentation

- [Design principles](docs/design-principles.md)
- [Documentation home](docs/00_ホーム/ホーム.md) (Japanese)
- [Signing policy](release/ios/policies/signing-policy.md) and [release policy](release/ios/policies/release-policy.md). The release policy's trigger table does not yet match the workflows; the table above is what runs.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Security

See [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE). Apple, Xcode, TestFlight and App Store are trademarks of Apple Inc. fastlane and GitHub are trademarks of their owners. iostation is not affiliated with or endorsed by any of them.
