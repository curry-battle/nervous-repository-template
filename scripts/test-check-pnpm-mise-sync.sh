#!/usr/bin/env bash
# scripts/check-pnpm-mise-sync.sh の最小テスト。
# 一致時 pass / 不一致時 fail / パース失敗時 fail を確認する。
# パース失敗のテストには、[tools] 以外のセクションにだけ値があるケースと、受け付けない形式 (inline table) を含める。
# このリポには専用テストフレームワークが無いため shell の自己完結テストとして書く。
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
TARGET="$SCRIPT_DIR/check-pnpm-mise-sync.sh"

if [ ! -f "$TARGET" ]; then
  echo "::error::target script not found: $TARGET"
  exit 1
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

mk_pkg() {
  # $1: pnpm version (例: 11.6.0)。空文字なら packageManager フィールドを出さない
  mkdir -p "$WORK/examples/docker-node"
  if [ -z "${1:-}" ]; then
    cat > "$WORK/examples/docker-node/package.json" <<'JSON'
{
  "name": "x",
  "version": "0.0.0",
  "private": true
}
JSON
  else
    cat > "$WORK/examples/docker-node/package.json" <<JSON
{
  "name": "x",
  "version": "0.0.0",
  "private": true,
  "packageManager": "pnpm@$1"
}
JSON
  fi
}

mk_mise() {
  # $1: pnpm version (例: 11.6.0)。空文字なら pnpm 行を出さない
  if [ -z "${1:-}" ]; then
    cat > "$WORK/mise.toml" <<'TOML'
[tools]
"aqua:gitleaks/gitleaks" = "8.30.1"
TOML
  else
    cat > "$WORK/mise.toml" <<TOML
[tools]
"aqua:gitleaks/gitleaks" = "8.30.1"
"aqua:pnpm/pnpm" = "$1"         # comment
TOML
  fi
}

run_target() {
  # $1: expected exit code (0 = pass, 非 0 = fail)
  set +e
  PKG_JSON="$WORK/examples/docker-node/package.json" MISE_TOML="$WORK/mise.toml" \
    bash "$TARGET" > "$WORK/out" 2>&1
  rc=$?
  set -e
  if [ "$rc" -ne "$1" ]; then
    echo "::error::expected exit $1 but got $rc"
    sed 's/^/  | /' "$WORK/out"
    exit 1
  fi
}

echo "--- case 1: matching versions should pass"
mk_pkg "11.6.0"; mk_mise "11.6.0"
run_target 0

echo "--- case 2: inline table under [tools] should fail even if another section matches"
mk_pkg "11.6.0"
cat > "$WORK/mise.toml" <<'TOML'
[tools]
"aqua:pnpm/pnpm" = { version = "11.6.1" }

[vars]
"aqua:pnpm/pnpm" = "11.6.0"
TOML
run_target 1

echo "--- case 3: mismatched versions should fail"
mk_pkg "11.6.0"; mk_mise "11.6.1"
run_target 1

echo "--- case 4: missing packageManager should fail (parse)"
mk_pkg ""; mk_mise "11.6.0"
run_target 1

echo "--- case 5: missing pnpm in mise.toml should fail (parse)"
mk_pkg "11.6.0"; mk_mise ""
run_target 1

echo "--- case 6: version inside a trailing comment should not be picked up"
mk_pkg "11.6.0"
cat > "$WORK/mise.toml" <<'TOML'
[tools]
"aqua:pnpm/pnpm" = { version = "11.6.1" } # previous = "11.6.0"
TOML
run_target 1

echo "--- case 7: duplicate pnpm lines under [tools] should fail (parse)"
mk_pkg "11.6.0"
cat > "$WORK/mise.toml" <<'TOML'
[tools]
"aqua:pnpm/pnpm" = "11.6.0"
"aqua:pnpm/pnpm" = "11.6.1"
TOML
run_target 1

echo "--- case 8: pnpm only outside [tools] should fail (parse)"
mk_pkg "11.6.0"
cat > "$WORK/mise.toml" <<'TOML'
[tools]
"aqua:gitleaks/gitleaks" = "8.30.1"

[vars]
"aqua:pnpm/pnpm" = "11.6.0"
TOML
run_target 1

echo "all tests passed."
