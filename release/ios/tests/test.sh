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

# --- GitHub secrets (gh is stubbed: it records what would be stored) ---
export STORE="$WORK/secrets"; mkdir -p "$STORE"
cat > "$WORK/bin/gh" <<'STUB'
#!/usr/bin/env bash
# Mirrors gh: --body wins over stdin whenever it is non-empty.
case "$1 $2" in
    "secret list") exit 0 ;;
    "secret set")
        name="$3"; shift 3; body=""
        while [[ $# -gt 0 ]]; do
            case "$1" in --body) body="$2"; shift 2 ;; *) shift 2 ;; esac
        done
        if [[ -n "$body" ]]; then printf '%s' "$body" > "$STORE/$name"; else cat > "$STORE/$name"; fi ;;
    *) exit 1 ;;
esac
STUB
chmod +x "$WORK/bin/gh"
printf '%s\n' MATCH_GIT_URL=git@github.com:example/certs.git MATCH_PASSWORD=example-pass \
    ASC_KEY_ID=ABCDE12345 ASC_ISSUER_ID=00000000-0000-0000-0000-000000000000 > .env.platform
GITHUB_REPOSITORY=example/app ./release/ios/scripts/setup_secrets.sh >/dev/null
check "secret values are stored, not a literal dash" test "$(cat "$STORE/MATCH_PASSWORD")" = example-pass

# --- env loading ---
printf '%s\n' 'MATCH_GIT_PRIVATE_KEY_PATH=~/.ssh/example_key' > .env.local
loaded() { bash -c 'source release/ios/scripts/ensure_idempotency.sh; load_env_layers "$PWD"; printf %s "${!1:-}"' _ "$1"; }
check "a leading ~/ in *_PATH values is expanded" test "$(loaded MATCH_GIT_PRIVATE_KEY_PATH)" = "$HOME/.ssh/example_key"
printf '{broken' > release/ios/config/env.schema.json
check "an unreadable schema fails instead of skipping validation" \
    bash -c '! bash -c "source release/ios/scripts/ensure_idempotency.sh; validate_env_schema \"\$PWD\""'

# --- fastlane config templates ---
render() { bash -c 'source release/ios/scripts/ensure_idempotency.sh; load_env_layers "$PWD"; derive_app_vars; envsubst < "release/ios/platform/templates/$1.template"' _ "$1"; }
no_leftovers() { local out; out="$(render "$1")" && ! grep -Eq '\$\{|__[A-Z_]+__' <<<"$out"; }
for t in Fastfile Appfile Matchfile; do check "${t} renders without leftover placeholders" no_leftovers "$t"; done
fastfile_is_ruby() { render Fastfile | ruby -c; }
check "rendered Fastfile is valid Ruby" fastfile_is_ruby
check "MATCH_TYPE defaults to appstore" test "$(loaded MATCH_TYPE)" = appstore

# --- init wizard (stubbed gh fails on anything that would create or change a repository) ---
rm -f .env.app .env.local
wizard_needs_app_name() {
    local out; out="$(bash release/ios/scripts/auto_provision.sh 2>&1 </dev/null)" && return 1
    grep -q 'APP_NAME' <<<"$out"
}
check "wizard stops before doing anything when APP_NAME is missing" wizard_needs_app_name

# Every value already supplied through .env.platform / .env.app must be reused.
printf '%s' 'APP_NAME=Demo' > .env.app   # no trailing newline on purpose
printf '\nAPP_DISPLAY_NAME=Demo\n' >> .env.app
printf '%s' 'APP_BUNDLE_ID=com.example.demo' >> .env.app
mkdir -p "$HOME/.ssh"
printf 'x\n-----BEGIN PRIVATE KEY-----\n' > "$HOME/AuthKey_ABCDE12345.p8"
printf '%s\n' 'ASC_KEY_PATH=~/AuthKey_ABCDE12345.p8' APPLE_TEAM_ID=A1B2C3D4E5 'MATCH_PASSWORD=p&ss|word' >> .env.platform
export REPO_CALLS="$WORK/repo-calls"
cat > "$WORK/bin/gh" <<'STUB'
#!/usr/bin/env bash
echo "$*" >> "$REPO_CALLS"
case "$*" in
    "repo view --json owner"*) echo example ;;
    *"repo create"*) exit 1 ;;
    *"--jq .size"*) echo 1 ;;
    *"/keys --jq"*) echo "ssh-ed25519 AAAAkeyFromAnotherMachine"; echo "match-ci-demo" ;;
    *) exit 0 ;;
esac
STUB
printf '1\n' > "$WORK/answers"
run_wizard() { python3 "$WORK/pty_run.py" bash release/ios/scripts/auto_provision.sh; }
cat > "$WORK/pty_run.py" <<'PY'
import os, pty, sys
pid, fd = pty.fork()
if pid == 0:
    os.execvp(sys.argv[1], sys.argv[1:])
os.write(fd, b"1\n")  # "keep current Bundle ID"
try:
    while os.read(fd, 1024):
        pass
except OSError:
    pass
sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
PY
check "wizard completes from existing configuration" run_wizard
check "wizard does not create a repository when MATCH_GIT_URL is set" bash -c '! grep -q "repo create" "$REPO_CALLS"'
check "wizard registers this machine's deploy key even if the title is taken" grep -q -- "--method POST" "$REPO_CALLS"
check "wizard does not generate a new MATCH_PASSWORD over the existing one" bash -c '! grep -q "^MATCH_PASSWORD=" .env.local'
check "wizard writes .env.local with mode 600" test "$(stat -f %Lp .env.local 2>/dev/null || stat -c %a .env.local)" = 600

echo "---"
[[ "$FAILED" -eq 0 ]] && echo "All tests passed"
exit "$FAILED"
