# renovate（依存更新）

- 参照: `renovate.json5`
- 抜き出すもの: `renovate.json5` から、有効化する manager（github-actions / pre-commit / mise / docker / npm 等）と該当する設定ブロック（`minimumReleaseAge` / `packageRules` / `pinDigests` 等）だけを対象リポの Renovate 設定にマージ。使わない manager のルールは持ち込まない。
- AskUser:
  - **実行方式**: Mend ホスト型 App / self-hosted(GHA)。self-hosted で `GITHUB_TOKEN` を使うと、PR の CI が承認待ちになり、自動では始まらないため、**GitHub App か PAT のトークンを使う**
  - **cooldown 日数**: `minimumReleaseAge`（既定 7d、major 14d 等）
  - **automerge**: しない / digest / patch のみ限定解禁
- 生成: なし
- 注意: 更新対象（Actions / pre-commit / mise / Docker / npm 等）が存在しなければモジュール不要。Dependabot と同 ecosystem で併走させない。pre-commit / mise / docker manager を有効化。pre-commit manager が SHA 固定の `rev` を更新できるのは `rev: <SHA>  # frozen: <tag>` の形のときだけ（`hook-rev-pin` を参照）。github-actions manager に `pinDigests: true` を設定するなら、`jdx/mise`（`jdx/mise-action` の `version:` で指定する mise 本体）だけ `pinDigests: false` にする packageRule も持ち込む。`jdx/mise-action` に `sha256:` を指定していないと Renovate が digest を取得できず、Dependency Dashboard に警告が出続けるためである。mise manager は `mise.toml` の bump と同じ PR で `mise.lock` も再生成する（mise 2026.7.12 以降が必要。`mise-lock-pin` を参照）。`@types/node` 等は runtime メジャーに合わせる `allowedVersions` を検討。
- 検証: `npx --package renovate -- renovate-config-validator renovate.json5`（validator はこのテンプレに含まれないため npx 経由で取得）
- GitHub 手動設定: [Renovate App](https://github.com/apps/renovate) を有効化（self-hosted なら GitHub App か PAT のトークンを用意）
- 依存: なし
