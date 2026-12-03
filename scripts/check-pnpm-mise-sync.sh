#!/usr/bin/env bash
# mise.toml の pnpm バージョンと examples/docker-node/package.json の packageManager が
# 一致しているかを pure-shell (sed/awk) で検証する。
# - ランタイム (node) を Non-Goal にしているため、node 非依存で実装する。
# - パース失敗 (どちらかが空) も fail させ、フォーマット変化で検査がすり抜けるのを防ぐ。
# CI (pnpm-mise-sync ジョブ) とローカル prek hook の両方から呼ばれる。
set -euo pipefail

PKG_JSON="${PKG_JSON:-examples/docker-node/package.json}"
MISE_TOML="${MISE_TOML:-mise.toml}"

# "packageManager": "pnpm@11.6.0" → 11.6.0
pkg_version=$(sed -n 's/.*"packageManager"[[:space:]]*:[[:space:]]*"pnpm@\([0-9][0-9.]*\)".*/\1/p' \
  "$PKG_JSON")

# [tools] セクション内の "aqua:pnpm/pnpm" = "11.6.0" → 11.6.0
# TOML を完全には解析しないので、受け付ける形をこの 1 つに絞る。
# 他セクションの同名キーは無視し、inline table など別の形式や重複がある場合は空を返してパース失敗にする。
mise_version=$(awk '
  /^[[:space:]]*\[/ { in_tools = ($0 ~ /^[[:space:]]*\[tools\][[:space:]]*(#.*)?$/); next }
  in_tools && /^[[:space:]]*"aqua:pnpm\/pnpm"[[:space:]]*=/ {
    count++
    # 行頭のキーから行末までを一体で照合し、行末コメント内の = "x.y.z" を値として拾わない
    if ($0 ~ /^[[:space:]]*"aqua:pnpm\/pnpm"[[:space:]]*=[[:space:]]*"[0-9][0-9.]*"[[:space:]]*(#.*)?$/) {
      v = $0
      sub(/^[^=]*=[[:space:]]*"/, "", v)
      sub(/".*$/, "", v)
    } else {
      bad = 1
    }
  }
  END { if (count == 1 && !bad) print v }
' "$MISE_TOML")

if [ -z "$pkg_version" ] || [ -z "$mise_version" ]; then
  echo "::error::could not parse pnpm version (pkg='$pkg_version' mise='$mise_version'); mise.toml must have exactly one '\"aqua:pnpm/pnpm\" = \"x.y.z\"' line under [tools]"
  exit 1
fi

if [ "$pkg_version" != "$mise_version" ]; then
  echo "::error::pnpm packageManager ($pkg_version) does not match mise.toml ($mise_version)"
  exit 1
fi

echo "pnpm version is in sync: $pkg_version"
