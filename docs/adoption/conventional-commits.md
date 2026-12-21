# conventional-commits（commit message の Conventional 強制）

- 参照: `.pre-commit-config.yaml`(conventional-pre-commit リポフック + `check-hook-rev-sha`)、`mise.toml`(prek)
- 抜き出すもの: `.pre-commit-config.yaml` の `conventional-pre-commit` リポブロック（`stages: [commit-msg]`、`args` に type 語彙）。設定ファイルは要らない。
- AskUser:
  - **type 語彙**（横断・最初に確定）: 標準セット(feat/fix/docs/refactor/perf/test/build/ci/chore/revert) / 最小 / その他
- 生成: なし
- 注意: commit message は **commit-msg hook（prek、ローカル）でのみ検証**。このテンプレに CI 検証ジョブは無い（squash で main に残るのは PR title で、それは `pr-title` が CI で検証する）。branch 名は検証しない（squash で main に残らず、リリースノートにも影響しないため）。`args` に `--strict` を付けないので merge / `fixup!` のコミットは通る。`git revert` の既定のメッセージ（`Revert "..."`）は通らないので、`revert: ...` に書き換える。件名の長さの上限は設定できない。bot のコミットはローカルのフックを通らないので除外設定は要らない。`args` は `scripts/check-vocab-sync.sh` が読むので、`args: [...]` の 1 行形式で書く。
- 検証: 規約違反の commit message がローカルで弾かれる（負例で確認）
- GitHub 手動設定: なし（ローカルフックのみ）
- 依存: `foundation`
