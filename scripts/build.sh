#!/usr/bin/env bash
# nekomo reproducible build script.
#
# Usage:
#   scripts/build.sh <goos> <goarch> <output-path>
#   scripts/build.sh all          # six-target baseline into dist/ + dist/SHA256SUMS
#
# Fixed build settings (see docs/REPRODUCIBLE.md):
#   CGO_ENABLED=0, -trimpath, -buildvcs=false, -ldflags "-s -w -buildid= ..."
#   explicit GOOS/GOARCH, version injected via -X constant.Version
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

NEKOMO_VERSION="${NEKOMO_VERSION:-1.19.36}"
NEKOMO_TAGS="${NEKOMO_TAGS:-}"   # space-separated build tags; baseline: none (no with_gvisor)

build_one() {
  local goos="$1" goarch="$2" out="$3"
  local ldflags="-s -w -buildid= -X github.com/metacubex/mihomo/constant.Version=${NEKOMO_VERSION}"
  local tag_args=()
  if [ -n "$NEKOMO_TAGS" ]; then
    tag_args=(-tags "$NEKOMO_TAGS")
  fi
  mkdir -p "$(dirname "$out")"
  CGO_ENABLED=0 GOOS="$goos" GOARCH="$goarch" GOFLAGS= GOTOOLCHAIN=local \
    go build -trimpath -buildvcs=false "${tag_args[@]}" -ldflags "$ldflags" -o "$out" .
  echo "built $out goos=$goos goarch=$goarch goversion=$(go env GOVERSION) tags=${NEKOMO_TAGS:-none}"
}

if [ "${1:-}" = "all" ]; then
  mkdir -p dist
  for goos in linux darwin windows; do
    for goarch in amd64 arm64; do
      ext=""
      [ "$goos" = "windows" ] && ext=".exe"
      build_one "$goos" "$goarch" "dist/nekomo_${goos}_${goarch}${ext}"
    done
  done
  (cd dist && sha256sum nekomo_* > SHA256SUMS)
  echo "wrote dist/SHA256SUMS"
  exit 0
fi

if [ "$#" -ne 3 ]; then
  echo "usage: $0 <goos> <goarch> <output-path> | $0 all" >&2
  exit 2
fi

build_one "$1" "$2" "$3"
