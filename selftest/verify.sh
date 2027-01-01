#!/usr/bin/env bash
# Checks what go-selftest.yml's dry-run releases built.
#
# Usage: selftest/verify.sh <dir holding the downloaded artifacts>
set -euo pipefail
cd "$1"
v=v0.0.0-dryrun

need() { [ -s "$1" ] || { echo "::error::missing $1"; exit 1; }; echo "ok   $1"; }
says() { # file, expected fragments...
  local out f
  out=$("$1"); shift
  for f in "$@"; do
    [[ "$out" == *"$f"* ]] || { echo "::error::'$out' lacks '$f'"; exit 1; }
  done
  echo "ok   $out"
}

for p in linux-amd64.tar.gz linux-arm64.tar.gz darwin-amd64.tar.gz darwin-arm64.tar.gz windows-amd64.zip; do
  need "release-binaries/selftest-$v-$p"
done
for p in linux-amd64.tar.gz darwin-arm64.tar.gz windows-amd64.zip; do
  need "release-binaries-${p%%.*}/selftest-$v-$p"
done
[ "$(find release-binaries -name '*.rpm' | wc -l)" -eq 2 ] || { echo "::error::expected 2 rpms"; exit 1; }
[ "$(find release-binaries -name '*.deb' | wc -l)" -eq 2 ] || { echo "::error::expected 2 debs"; exit 1; }

tmp=$(mktemp -d)
mkdir "$tmp/plain" "$tmp/cgo" "$tmp/deb"
tar xzf "release-binaries/selftest-$v-linux-amd64.tar.gz" -C "$tmp/plain"
tar xzf "release-binaries-linux-amd64/selftest-$v-linux-amd64.tar.gz" -C "$tmp/cgo"
dpkg-deb -x release-binaries/*_amd64.deb "$tmp/deb"

unzip -q "release-binaries-windows-amd64/selftest-$v-windows-amd64.zip" -d "$tmp/win"
unzip -q "release-binaries/selftest-$v-windows-amd64.zip" -d "$tmp/win-cross"

for d in "$tmp/plain" "$tmp/cgo" "$tmp/win" "$tmp/win-cross" "$tmp/deb/usr/share/doc/selftest"; do
  need "$d/LICENSE"
  grep -q '^==== Go 1' "$d/THIRD_PARTY_LICENSES.txt" || { echo "::error::no Go licence in $d"; exit 1; }
done
[ -z "$(find . -name '*LICENSE*')" ] || { echo "::error::the licences would be release assets"; exit 1; }

says "$tmp/plain/selftest" "hello plain" "$v" release
says "$tmp/deb/usr/bin/selftest" "hello plain" "$v" deb
says "$tmp/cgo/selftest" "cgo 42" "$v"
