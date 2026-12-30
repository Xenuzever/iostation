#!/usr/bin/env bash
# setup_fastlane.sh — Install the gem bundle only if missing

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/ensure_idempotency.sh"

log_step "Checking fastlane installation"

REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
export BUNDLE_GEMFILE="${REPO_ROOT}/release/ios/platform/Gemfile"

# Every caller runs "bundle exec fastlane", so what matters is that the bundle
# is installed, not whether a fastlane binary happens to be on PATH.
require_command "bundle" "gem install bundler"

if bundle check >/dev/null 2>&1; then
    log_ok "Gem bundle already installed"
else
    log_info "Installing from Gemfile: ${BUNDLE_GEMFILE}"
    bundle install
    log_ok "Gem bundle installed"
fi
