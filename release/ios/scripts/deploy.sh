#!/usr/bin/env bash
# release/ios/scripts/deploy.sh — Run the CI fastlane lanes on your own machine
#
# Usage:
#   ./release/ios/scripts/deploy.sh [--run-number N] [beta|release|test]
#
# Settings load from .env.platform, .env.app, then .env.local (later files win);
# they stand in for the GitHub Secrets used in CI.
#
# Everything app-specific comes from the .env files, so this script needs no
# editing in a repository created from the template.
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# Repository root, seen from release/ios/scripts/
REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"

# ── Help ────────────────────────────────────────────────────────────────────
usage() {
    cat <<EOF
Usage: $(basename "$0") [--run-number N] [lane]

Build and deploy with the local Xcode, the way GitHub Actions does.

Options:
  --run-number N   Base of the build number (build = N + 1000).
                   Derived from the current date and time if omitted
  --help, -h       Show this help

Lanes:
  beta     (default) Build and upload to TestFlight
  release  Upload to the App Store
  test     Run tests only

Examples:
  ./release/ios/scripts/deploy.sh
  ./release/ios/scripts/deploy.sh --run-number 200
  ./release/ios/scripts/deploy.sh release
EOF
}

# ── Arguments ───────────────────────────────────────────────────────────────
LANE="beta"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --run-number)
            export GITHUB_RUN_NUMBER="$2"
            shift 2
            ;;
        --help|-h)
            usage; exit 0
            ;;
        beta|release|test)
            LANE="$1"; shift
            ;;
        *)
            echo "Error: unknown argument '$1'" >&2
            usage; exit 1
            ;;
    esac
done

# ── Load .env files (later files win) ───────────────────────────────────────
source "$SCRIPT_DIR/ensure_idempotency.sh"
echo "▶ Loading settings..."
load_env_layers "$REPO_ROOT"

# ── Required values ─────────────────────────────────────────────────────────
if [[ -z "${APP_NAME:-}" ]]; then
    echo "Error: APP_NAME is not set. Check .env.app." >&2
    exit 1
fi
if [[ -z "${MATCH_PASSWORD:-}" ]]; then
    echo "Error: MATCH_PASSWORD is not set. Check .env.platform." >&2
    exit 1
fi

# ── Variables CI would set ──────────────────────────────────────────────────

# Project path for xcodebuild, as in the CI workflow.
export APP_SCHEME="$APP_NAME"
# Absolute, so that project_path_for_ci in the Fastfile returns it unchanged
# even though GITHUB_WORKSPACE is not set.
export XCODE_PROJECT_PATH="$REPO_ROOT/apps/ios/${APP_NAME}.xcodeproj"

# ASC key: pass the local .p8 path as ASC_KEY_PATH_CI. The Fastfile prefers it
# over ASC_KEY_CONTENT.
#
if [[ -n "${ASC_KEY_PATH:-}" && -f "${ASC_KEY_PATH}" ]]; then
    export ASC_KEY_PATH_CI="$ASC_KEY_PATH"
    # asc_api_key_from_env in the Fastfile still requires ASC_KEY_CONTENT,
    # so fill it from the file too.
    export ASC_KEY_CONTENT
    ASC_KEY_CONTENT="$(cat "$ASC_KEY_PATH")"
    echo "  ASC key: $ASC_KEY_PATH"
elif [[ -z "${ASC_KEY_CONTENT:-}" ]]; then
    echo "Error: no file at ASC_KEY_PATH and ASC_KEY_CONTENT is empty." >&2
    echo "       Set ASC_KEY_PATH=/path/to/AuthKey_XXXXXX.p8 in .env.local." >&2
    exit 1
fi

# match SSH key: read the file into MATCH_GIT_PRIVATE_KEY
if [[ -n "${MATCH_GIT_PRIVATE_KEY_PATH:-}" && -f "${MATCH_GIT_PRIVATE_KEY_PATH}" ]]; then
    export MATCH_GIT_PRIVATE_KEY
    MATCH_GIT_PRIVATE_KEY="$(cat "$MATCH_GIT_PRIVATE_KEY_PATH")"
    echo "  match SSH key: $MATCH_GIT_PRIVATE_KEY_PATH"
fi

# Build number base: MMDDHHmm when not given
# build number = GITHUB_RUN_NUMBER + 1000 (as in the Fastfile)
if [[ -z "${GITHUB_RUN_NUMBER:-}" ]]; then
    GITHUB_RUN_NUMBER="$(date '+%m%d%H%M')"
    export GITHUB_RUN_NUMBER
fi
BUILD_NUMBER=$((10#${GITHUB_RUN_NUMBER} + 1000))

# ── Summary ─────────────────────────────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo " App         : $APP_NAME"
echo " Project     : $XCODE_PROJECT_PATH"
echo " Xcode       : $(xcodebuild -version | head -1)"
echo " Lane        : $LANE"
echo " Build #     : $BUILD_NUMBER  (run_number=$GITHUB_RUN_NUMBER)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── Run fastlane ────────────────────────────────────────────────────────────
cd "$REPO_ROOT/release/ios/platform"
bundle install --quiet
bundle exec fastlane "$LANE"
