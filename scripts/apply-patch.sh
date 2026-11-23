#!/usr/bin/env bash
# Clone upstream T3 Code at the pinned commit into <dir> and apply the patch.
#
#   scripts/apply-patch.sh <dir>
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="${1:?usage: apply-patch.sh <dir>}"
# shellcheck source=../UPSTREAM
source "$root/UPSTREAM"

if [[ ! -d "$dest/.git" ]]; then
  git init -q "$dest"
  git -C "$dest" remote add origin "https://github.com/$UPSTREAM_REPOSITORY.git"
fi
git -C "$dest" fetch -q --depth 1 origin "refs/tags/v$UPSTREAM_VERSION"
actual="$(git -C "$dest" rev-parse FETCH_HEAD^{commit})"
if [[ "$actual" != "$UPSTREAM_COMMIT" ]]; then
  echo "v$UPSTREAM_VERSION resolves to $actual, expected $UPSTREAM_COMMIT" >&2
  exit 1
fi
git -C "$dest" checkout -q --force "$UPSTREAM_COMMIT"
git -C "$dest" clean -qfdx -e node_modules
git -C "$dest" apply --index "$root/patches/t3code-cloudflare-access.patch"
echo "patched $UPSTREAM_REPOSITORY@v$UPSTREAM_VERSION in $dest"
