#!/usr/bin/env bash
# .pre-commit-config.yaml の全 hook rev が full commit SHA で固定され、行末に "# frozen: <tag>" が付いているか検証する。
# frozen コメントを求めるのは、Renovate の pre-commit manager がこの形のときだけタグを読めるため。
#
# --remote を付けると、rev が "# frozen:" のタグの指すコミットと一致するかも確かめる。
# 注釈付きタグのオブジェクトの SHA も 40 桁の 16 進数なので、形の検査だけではコミットでない SHA を見逃すため。
# remote 側に問い合わせるのでネットワークが要る。
# CI（pin-hooks ジョブ）は --remote 付き、ローカル prek hook は付けずに呼ぶ。
set -euo pipefail

config=.pre-commit-config.yaml

remote=false
case "${1:-}" in
  "") ;;
  --remote) remote=true ;;
  *) echo "usage: $0 [--remote]" >&2; exit 2 ;;
esac

awk '
  /^[[:space:]]*rev:/ {
    v = $2; gsub(/["'\'']/, "", v)
    if (v !~ /^[0-9a-f]{40}$/) { print "rev not SHA-pinned -> " $0; bad = 1 }
    else if ($0 !~ /[[:space:]]#[[:space:]]*frozen:[[:space:]]*[^[:space:]]+/) {
      print "rev missing \"# frozen: <tag>\" comment -> " $0; bad = 1
    }
  }
  END { if (bad) exit 1; else print "all hook revs are SHA-pinned with frozen tags." }
' "$config"

if ! "$remote"; then
  exit 0
fi

# 形の検査を通った後なので、rev 行は「rev: <SHA>  # frozen: <tag>」の形をしている。
# 直前の "- repo:" の値と組にして「<repo> <rev> <tag>」を 1 行ずつ出す。
pins=$(awk '
  /^[[:space:]]*-[[:space:]]*repo:/ { repo = $3; gsub(/["'\'']/, "", repo) }
  /^[[:space:]]*rev:/ {
    rev = $2; gsub(/["'\'']/, "", rev)
    tag = $0; sub(/.*#[[:space:]]*frozen:[[:space:]]*/, "", tag); sub(/[[:space:]].*/, "", tag)
    print repo, rev, tag
  }
' "$config")

bad=0
mismatch=0
while read -r repo rev tag; do
  [ -n "$repo" ] || continue
  # 存在しない repo などで認証を求められても、入力待ちで止まらず失敗させる。
  if ! refs=$(GIT_TERMINAL_PROMPT=0 git ls-remote "$repo" "refs/tags/$tag^{}" "refs/tags/$tag"); then
    echo "failed to query tags -> $repo"; bad=1; continue
  fi
  # 注釈付きタグでは "refs/tags/<tag>" の行がタグのオブジェクト、"^{}" の行がタグの指すコミットを指す。
  # 軽量タグには "^{}" の行が無く、"refs/tags/<tag>" の行がそのままコミットを指す。
  commit=$(awk -v ref="refs/tags/$tag^{}" '$2 == ref { print $1 }' <<<"$refs")
  if [ -z "$commit" ]; then
    commit=$(awk -v ref="refs/tags/$tag" '$2 == ref { print $1 }' <<<"$refs")
  fi
  if [ -z "$commit" ]; then
    echo "tag not found -> $repo $tag"; bad=1
  elif [ "$commit" != "$rev" ]; then
    echo "rev is not the commit of tag $tag -> $repo rev $rev, expected $commit"
    bad=1; mismatch=1
  fi
done <<<"$pins"

if [ "$mismatch" -ne 0 ]; then
  echo "regenerate the revs with \"prek auto-update --freeze\" instead of copying SHAs by hand."
fi
if [ "$bad" -ne 0 ]; then
  exit 1
fi
echo "all hook revs match the commits of their frozen tags."
