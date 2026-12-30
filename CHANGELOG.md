# Changelog

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed

- **Breaking:** the project is now called iostation (formerly `ios-release-platform`).
- **Breaking:** product code moved to `apps/ios/`, release tooling to `release/ios/`, and workflows to `ios-ci.yml` / `ios-deploy.yml`.
- **Breaking:** `README_ja.md` is now `README.ja.md`.
- `envsubst` is checked as a prerequisite.
- The wizard requires `APP_NAME` and `APP_DISPLAY_NAME` and reuses values from every `.env` file.

### Added

- Interactive setup wizard for `bootstrap.sh --init`, and `deploy.sh` for local releases.
- Offline tests, design principles, license, security policy and contribution guide.

### Fixed

- GitHub Secrets were stored as a literal `-`. **Re-run `bootstrap.sh --init --force-secrets`.**
- Release scripts were not executable.
- Generated apps had no icon images.
- A display name containing `&`, `|` or `"` broke project generation.
- `~/` in path variables was not expanded.
- `Appfile` contained an unexpanded expression. Delete the generated fastlane files and run `bootstrap.sh`.
- A global fastlane install prevented `bundle install`.
- A second machine's deploy key was not registered.
- CI reported success when tests failed, and ran `.env.app` through `eval`.
- An unreadable settings schema skipped validation.
