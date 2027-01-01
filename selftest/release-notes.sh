#!/usr/bin/env bash
# Runs go-release.yml's "Assemble release body" step on a made-up repository
# and checks the text. With a checkout and a tag it prints that release's text
# instead.
#
# Usage: selftest/release-notes.sh [<checkout> <tag>]     (needs PyYAML)
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 - > "$tmp/step.sh" <<'PY'
import yaml
steps = yaml.safe_load(open(".github/workflows/go-release.yml"))["jobs"]["release"]["steps"]
print(next(s["run"] for s in steps if s.get("id") == "notes"))
PY

assemble() { # checkout, tag, artifacts, image, install
  (cd "$1" && TAG=$2 NAME=tool REPO=Anastylosis/tool OWNER=Anastylosis ARTIFACTS=$3 DOCKER_IMAGE=$4 INSTALL=$5 \
    RUNNER_TEMP=$tmp bash -euo pipefail "$tmp/step.sh" > /dev/null)
}

if [ $# = 2 ]; then
  git clone -q "$1" "$tmp/repo"
  git -C "$tmp/repo" -c advice.detachedHead=false checkout -q "$2"
  assemble "$tmp/repo" "$2" false '' ''
  cat "$tmp/repo/RELEASE_BODY.md"
  exit
fi

fail() { echo "::error::$1"; cat "$tmp/repo/RELEASE_BODY.md"; exit 1; }
has() { grep -qF -- "$1" "$tmp/repo/RELEASE_BODY.md" || fail "no '$1'"; echo "ok   $1"; }
lacks() { ! grep -qF -- "$1" "$tmp/repo/RELEASE_BODY.md" || fail "has '$1'"; echo "ok   without $1"; }
opens() { [ "$(head -1 "$tmp/repo/RELEASE_BODY.md")" = "$1" ] || fail "does not open with '$1'"; echo "ok   opens with $1"; }

git init -q "$tmp/repo"
cd "$tmp/repo"
git config user.name selftest
git config user.email selftest@example.test
git config commit.gpgsign false
git config tag.gpgsign false
mkdir docs
echo guide > docs/guide.md
git add .
git commit -qm "first"
git tag v0.1.0
assemble . v0.1.0 false '' ''
opens "## Changes"
has " first"

git commit -q --allow-empty -m "second"
git tag -a v0.2.0 -m "v0.2.0: works again" -m "Fixed:
- a list that is
  wrapped, see docs/guide.md
- \`docs/guide.md\` as code

Co-Authored-By: Somebody <somebody@example.test>
Co-authored-by: Else <else@example.test>"
assemble . v0.2.0 true ghcr.io/x/tool 'docker pull ghcr.io/x/tool:{{version}}'
opens "**works again**"
has "### Fixed"
has "- a list that is wrapped, see [docs/guide.md](https://github.com/Anastylosis/tool/blob/v0.2.0/docs/guide.md)"
has '- `docs/guide.md` as code'
lacks "example.test"
has "docker pull ghcr.io/x/tool:0.2.0"
has "<summary>1 commit</summary>"
has "tool-v0.2.0-linux-amd64.tar.gz"
has "--format '{{json .Manifest}}'"
lacks " first"

printf '# Changelog\n\n## v0.3.0 (2026-01-02) — faster\n\nOne\nparagraph, [guide](docs/guide.md#top).\n\n```sh\na\nb\n```\n\n## v0.2.0 (2026-01-01)\n\nold\n' > CHANGELOG.md
git add .
git commit -qm "third"
git tag -a v0.3.0 -m "v0.3.0" -m "not this"
assemble . v0.3.0 false '' 'go get x'
opens "**faster**"
has "One paragraph, [guide](https://github.com/Anastylosis/tool/blob/v0.3.0/docs/guide.md#top)."
[ "$(grep -A1 -x a RELEASE_BODY.md | tail -1)" = b ] || fail "joined the lines of a code block"
lacks "not this"
lacks "old"
lacks "Verify"
