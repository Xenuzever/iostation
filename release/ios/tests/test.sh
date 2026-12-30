#!/usr/bin/env bash
# Offline regression tests for release/ios. No network, no Apple or GitHub calls.
# Works on a temporary copy of the repository with a stubbed `gh`.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd)"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/repo/apps/ios" "$WORK/bin" "$WORK/home"
cp -R "$REPO_ROOT/release" "$WORK/repo/release"
export HOME="$WORK/home" PATH="$WORK/bin:$PATH"
# Ignore whatever the developer has exported.
unset APP_NAME APP_DISPLAY_NAME APP_BUNDLE_ID APPLE_TEAM_ID MATCH_GIT_URL MATCH_PASSWORD \
      MATCH_TYPE ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_PATH MATCH_GIT_PRIVATE_KEY_PATH GITHUB_REPOSITORY
cd "$WORK/repo"

command -v envsubst >/dev/null || { echo "envsubst is required (brew install gettext)"; exit 1; }

FAILED=0
check() { # check <name> <command...>
    local name="$1"; shift
    if "$@" >/dev/null 2>&1; then echo "ok   - ${name}"; else echo "FAIL - ${name}"; FAILED=1; fi
}

# --- project generation ---
printf '%s\n' APP_NAME=Demo 'APP_DISPLAY_NAME=Tom & "Co" | A\B' APP_BUNDLE_ID=com.example.demo APPLE_TEAM_ID=A1B2C3D4E5 > .env.app
./release/ios/scripts/create_project.sh >/dev/null
ICONS=apps/ios/Demo/Assets.xcassets/AppIcon.appiconset
icons_complete() {
    local f
    grep -o '"filename" *: *"[^"]*"' "$ICONS/Contents.json" | sed 's/.*: *"//;s/"$//' | while read -r f; do
        [[ -f "$ICONS/$f" ]] || exit 1
    done
}
check "every app icon listed in Contents.json is generated" icons_complete
check "display name with & \" | \\ survives generation" \
    grep -qF 'INFOPLIST_KEY_CFBundleDisplayName = "Tom & \"Co\" | A\\B";' apps/ios/Demo.xcodeproj/project.pbxproj
check "generated project file parses" plutil -lint apps/ios/Demo.xcodeproj/project.pbxproj

echo "---"
[[ "$FAILED" -eq 0 ]] && echo "All tests passed"
exit "$FAILED"
