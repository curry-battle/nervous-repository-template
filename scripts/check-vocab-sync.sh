#!/usr/bin/env bash
# Conventional Commits の type 語彙が 3 箇所で一致しているか検証する（手動同期のドリフト防止）。
#   1) .pre-commit-config.yaml  conventional-pre-commit の args
#   2) pr-validation.yml       semantic-pull-request の types
#   3) release-please-config.json  changelog-sections の type
set -euo pipefail

RP=release-please-config.json
PRV=.github/workflows/pr-validation.yml
PC=.pre-commit-config.yaml

# conventional-pre-commit の hook 定義の中にある args: [...] を 1 行の flow 形式として読む。
# -- で始まるオプションは語彙ではないので除く。
commit_types=$(awk '
  /id:[[:space:]]*conventional-pre-commit[[:space:]]*$/ { f = 1; next }
  f && /^[[:space:]]*- id:/ { f = 0 }
  f && /^[[:space:]]*args:[[:space:]]*\[/ {
    sub(/^[^[]*\[/, ""); sub(/\].*$/, "")
    n = split($0, a, ",")
    for (i = 1; i <= n; i++) { gsub(/[[:space:]"'\'']/, "", a[i]); if (a[i] != "" && a[i] !~ /^--/) print a[i] }
    f = 0
  }
' "$PC" | sort -u)

if [ -z "$commit_types" ]; then
  echo "::error::${PC} の conventional-pre-commit から args の type 語彙を読めませんでした（args: [...] の 1 行形式で書いてください）"
  exit 1
fi

pr_types=$(awk '
  /types: \|/        { f = 1; next }
  f && /requireScope/ { f = 0 }
  f && /^[[:space:]]+[a-z]+[[:space:]]*$/ { gsub(/[[:space:]]/, ""); print }
' "$PRV" | sort -u)

rp_types=$(jq -r '.["changelog-sections"][].type' "$RP" | sort -u)

fail=0
compare() {
  local name=$1 val=$2
  if [ "$val" != "$commit_types" ]; then
    echo "::error::type vocabulary mismatch: ${name} が conventional-pre-commit の args と異なります"
    echo "--- conventional-pre-commit args ---"; echo "$commit_types" | tr '\n' ' '; echo
    echo "--- ${name} ---";                     echo "$val" | tr '\n' ' '; echo
    fail=1
  fi
}
compare pr_types "$pr_types"
compare rp_types "$rp_types"

if [ "$fail" -eq 0 ]; then
  echo "type vocabulary is in sync across all sources:"
  echo "$commit_types" | tr '\n' ' '; echo
fi
exit "$fail"
