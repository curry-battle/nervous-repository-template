#!/usr/bin/env bash
# .pre-commit-config.yaml の全 hook rev が full commit SHA で固定され、行末に "# frozen: <tag>" が付いているか検証する。
# frozen コメントを求めるのは、Renovate の pre-commit manager がこの形のときだけタグを読めるため。
# CI（pin-hooks ジョブ）とローカル prek hook の両方から呼ばれる。
set -euo pipefail

awk '
  /^[[:space:]]*rev:/ {
    v = $2; gsub(/["'\'']/, "", v)
    if (v !~ /^[0-9a-f]{40}$/) { print "rev not SHA-pinned -> " $0; bad = 1 }
    else if ($0 !~ /[[:space:]]#[[:space:]]*frozen:[[:space:]]*[^[:space:]]+/) {
      print "rev missing \"# frozen: <tag>\" comment -> " $0; bad = 1
    }
  }
  END { if (bad) exit 1; else print "all hook revs are SHA-pinned with frozen tags." }
' .pre-commit-config.yaml
