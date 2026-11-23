#!/usr/bin/env bash
# Build the patched t3 CLI archive for the host platform.
#
#   scripts/build.sh <output-dir>
#
# Clones upstream T3 Code at the pinned commit, applies the patch, and writes
# t3-<version>-<platform>-<arch>.tar.gz to <output-dir>. Requires git, cargo,
# and vp (Vite+), which selects the Node.js version upstream pins.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$(mkdir -p "${1:?usage: build.sh <output-dir>}" && cd "$1" && pwd)"
# shellcheck source=../UPSTREAM
source "$root/UPSTREAM"

work="${T3_BUILD_WORKDIR:-$(mktemp -d)}"
src="$work/t3code"

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) platform=mac arch=arm64 key=darwin-arm64 ;;
  Linux-x86_64) platform=linux arch=x64 key=linux-x64 ;;
  Linux-aarch64 | Linux-arm64) platform=linux arch=arm64 key=linux-arm64 ;;
  *) echo "unsupported host: $(uname -s)-$(uname -m)" >&2; exit 1 ;;
esac

"$root/scripts/apply-patch.sh" "$src"

cd "$src"
# Upstream stamps the release version at build time; the tagged package.json lags behind.
node scripts/update-release-package-versions.ts "$UPSTREAM_VERSION"
vp install --frozen-lockfile
vp run --filter t3 build
node apps/server/scripts/cli.ts build-exe

cargo build --locked --release --manifest-path native/resource-monitor/Cargo.toml
mkdir -p "$work/resource-monitor/$key"
cp native/resource-monitor/target/release/t3-resource-monitor "$work/resource-monitor/$key/"

node scripts/build-cli-archive.ts \
  --platform "$platform" \
  --arch "$arch" \
  --version "$UPSTREAM_VERSION" \
  --resource-monitor-dir "$work/resource-monitor" \
  --output-dir "$out"

archive="$out/t3-$UPSTREAM_VERSION-$key.tar.gz"
node scripts/smoke-cli-archive.ts --archive "$archive" --expect-version "$UPSTREAM_VERSION"

# The patched command must be present in the shipped executable.
check="$(mktemp -d)"
tar -xzf "$archive" -C "$check"
"$check/t3-$UPSTREAM_VERSION-$key/t3" connect access --help | grep -q "enable"
echo "built $archive"
