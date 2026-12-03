# mise-lock-pin（mise 管理ツールの checksum 固定）

- 参照: `mise.toml`(`[tools]` + `[settings]`)、`mise.lock`、`.github/workflows/pr-validation.yml`(mise-lock ジョブ)、`.github/CODEOWNERS`
- 抜き出すもの: `mise.toml` の `[tools]`（必要なツールの行だけ）と `[settings]`（`lockfile = true` / `locked = true`）、`pr-validation.yml` の `mise-lock` ジョブ、`.github/CODEOWNERS`（`mise.toml` / `mise.lock` 変更の maintainer ゲート）。
- AskUser:
  - 管理するツール一覧（mise の aqua backend で `"aqua:owner/repo" = "x.y.z"` と書けること、つまり aqua registry に定義があることを事前確認する）。hadolint は除外する方針（mise に載せず CI=hadolint-action / ローカル=remote pre-commit hook の経路を維持。詳細は [design.md](../design.md) の「依存の監査」節）
  - サポートするプラットフォーム（`mise lock --platform` に渡す値。CI=`linux-x64` + 開発機=`macos-arm64` 等）
  - CODEOWNERS の owner（maintainer の @user / @org/team）
- 生成: `mise lock --platform linux-x64,macos-arm64` で `mise.lock` を生成（**手書き禁止、別環境からのコピー禁止**）。`mise install` が通ることを確認。
- 注意:
  - **`[settings] locked = true`** を必ず付ける（`mise.lock` に URL とチェックサムが無いツールの install を fail させる fail-closed）。初回は `mise.lock` が無いと `mise install` が失敗するため、生成手順は `foundation` の bootstrap 順序に従う。CODEOWNERS は default branch の branch protection で "Require review from Code Owners" を ON にしないと無効になる。mise で入れたツールを実行するジョブは `security-audit.yml` 側で trusted config step（信頼済みの `mise.toml` / `mise.lock` でツールを入れる）と push:main 検証を組む（`workflow-lint` / `secret-scan` / `dependency-audit` を入れるならセットで）。
  - CI の mise 本体は `jdx/mise-action`（SHA pin、`version:` で mise の版を固定、`install: false` / `cache: false` / `env: false` / `export_path: false` / `add_shims_to_path: false`）で入れ、checkout より前に置く（action が cwd で実行する `mise ls` / `mise env` に PR head の設定を読ませないため）。action は `env: false` でも `MISE_TRUSTED_CONFIG_PATHS`（既定は workspace）を後続 step に書き出すので、action の step の `env` に `MISE_TRUSTED_CONFIG_PATHS: ${{ runner.temp }}/mise-trusted` を書いて workspace が信頼されるのを防ぐ。`mise lock` と `mise install` を実行する step には、来歴検証の GitHub API が未認証の rate limit で落ちないよう `MISE_GITHUB_TOKEN: ${{ github.token }}` を渡す。`mise-lock` ジョブはジョブ全体に `MISE_SAFE=1` を付ける。`version:` は Renovate の github-actions manager が `jdx/mise` として追従する。mise を上げる PR で `mise-lock` ジョブが fail したら、lockfile の形式が変わったためなので、新しいバージョンの mise で `mise.lock` を作り直す。
  - `mise.lock` の再生成は、Renovate の mise manager が `mise.toml` の bump と同じ PR で行う想定（Renovate 側の mise が 2026.7.12 以降の場合）。再生成されなかった場合は `mise-lock` ジョブが fail するので、最初の Renovate PR で確かめ、だめなら再生成の手段を別に用意する。
  - `mise-lock` ジョブは `mise lock --check` ではなく、`mise.lock` を消して作り直し `git diff --exit-code` で比べる。`--check` は version の整合性しか確認せず、URL / checksum の改ざんを検出できないため。
- 検証: `rm mise.lock && MISE_SAFE=1 mise lock --platform linux-x64,macos-arm64 && git diff --exit-code -- mise.lock`（作り直した lock がコミット済みの内容と一致すること。safe mode では設定経由のコード実行やツールの実行は行われない）／`mise install` が通ること
- GitHub 手動設定:
  - **（hard 条件）**: `.github/CODEOWNERS` を有効化するため、default branch の branch protection で **"Require review from Code Owners"** を ON にする。これが無いと CODEOWNERS は単なる通知になり、mise 設定改変の maintainer ゲートが機能しない。
  - **（任意・運用次第）**: `mise-lock` ジョブを `main` の Branch protection で required check 化
- 依存: `foundation`（mise）
