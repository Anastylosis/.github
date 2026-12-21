#!/usr/bin/env bash
# Lists tool versions pinned in the workflows that are behind upstream, as a
# Markdown table on stdout. Prints nothing when every pin is current. Covers
# the pins Dependabot cannot see: input defaults and actionlint.
#
# Fails if a pin cannot be found or looked up, so a renamed input cannot
# silently drop out of the report.
#
# Usage: scripts/check-tool-pins.sh        (needs curl, jq, gh)
set -euo pipefail
cd "$(dirname "$0")/.."

# The default of input $2 in workflow $1.
pin() {
  awk -v key="      $2:" '
    $0 == key { on = 1; next }
    on && /^      [^ ]/ { exit }
    on && $1 == "default:" { gsub(/\047/, "", $2); print $2; exit }
  ' ".github/workflows/$1"
}

go_latest() { curl -fsS --retry 3 "https://proxy.golang.org/$1/@latest" | jq -er .Version; }
pypi_latest() { curl -fsS --retry 3 "https://pypi.org/pypi/$1/json" | jq -er .info.version; }
gh_latest() { gh api "repos/$1/releases/latest" --jq .tag_name; }

rows=""
check() { # name, where, pinned, latest
  if [ -z "$3" ] || [ -z "$4" ]; then
    echo "error: no version for $1 in $2 (pinned '$3', latest '$4')" >&2
    exit 1
  fi
  if [ "${3#v}" != "${4#v}" ]; then
    rows+="| $1 | \`$2\` | $3 | $4 |"$'\n'
  fi
}

v=$(go_latest gotest.tools/gotestsum)
check gotestsum go-ci.yml "$(pin go-ci.yml gotestsum-version)" "$v"
v=$(go_latest github.com/golangci/golangci-lint/v2)
check golangci-lint go-ci.yml "$(pin go-ci.yml golangci-lint-version)" "$v"
v=$(go_latest golang.org/x/vuln)
check govulncheck go-ci.yml "$(pin go-ci.yml govulncheck-version)" "$v"
v=$(go_latest github.com/goreleaser/nfpm/v2)
check nfpm go-release.yml "$(pin go-release.yml nfpm-version)" "$v"
v=$(pypi_latest pip-audit)
check pip-audit python-ci.yml "$(pin python-ci.yml pip-audit-version)" "$v"
v=$(pypi_latest pytest-cov)
check pytest-cov python-ci.yml "$(pin python-ci.yml pytest-cov-version)" "$v"
v=$(gh_latest opentofu/opentofu)
check OpenTofu tofu-ci.yml "$(pin tofu-ci.yml tofu-version)" "$v"
check OpenTofu tofu-apply.yml "$(pin tofu-apply.yml tofu-version)" "$v"
v=$(gh_latest stashapp/stash)
image=$(pin stash-integration.yml stash-image)
check Stash stash-integration.yml "${image##*:}" "$v"
v=$(gh_latest rhysd/actionlint)
check actionlint self-check.yml \
  "$(grep -oE 'actionlint/v[0-9.]+' .github/workflows/self-check.yml | cut -d/ -f2)" "$v"

if [ -n "$rows" ]; then
  printf '| Tool | Where | Pinned | Latest |\n|---|---|---|---|\n%s' "$rows"
fi
