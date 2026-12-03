#!/usr/bin/env bash
# mise.toml の pnpm バージョンと examples/docker-node/package.json の packageManager が
# 一致しているかを pure-shell (grep/sed) で検証する。
# - ランタイム (node) を Non-Goal にしているため、node 非依存で実装する。
# - パース失敗 (どちらかが空) も fail させ、フォーマット変化で検査がすり抜けるのを防ぐ。
# CI (pnpm-mise-sync ジョブ) とローカル prek hook の両方から呼ばれる。
set -euo pipefail

PKG_JSON="${PKG_JSON:-examples/docker-node/package.json}"
MISE_TOML="${MISE_TOML:-mise.toml}"

# "packageManager": "pnpm@11.6.0" → 11.6.0
pkg_version=$(sed -n 's/.*"packageManager"[[:space:]]*:[[:space:]]*"pnpm@\([0-9][0-9.]*\)".*/\1/p' \
  "$PKG_JSON")
# "aqua:pnpm/pnpm" = "11.6.0"   (backend 接頭辞と v は任意)  → 11.6.0
mise_version=$(sed -n 's#^[[:space:]]*"\{0,1\}\(aqua:\)\{0,1\}pnpm/pnpm"\{0,1\}[[:space:]]*=[[:space:]]*"v\{0,1\}\([0-9][0-9.]*\)".*#\2#p' \
  "$MISE_TOML")

if [ -z "$pkg_version" ] || [ -z "$mise_version" ]; then
  echo "::error::could not parse pnpm version (pkg='$pkg_version' mise='$mise_version')"
  exit 1
fi

if [ "$pkg_version" != "$mise_version" ]; then
  echo "::error::pnpm packageManager ($pkg_version) does not match mise.toml ($mise_version)"
  exit 1
fi

echo "pnpm version is in sync: $pkg_version"
