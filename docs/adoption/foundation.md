# foundation（共通基盤: prek + mise）

- 参照: `.pre-commit-config.yaml`、`mise.toml`、`mise.lock`
- 抜き出すもの: `.pre-commit-config.yaml` の骨組み（`default_stages: [pre-commit]` と、各モジュールの hook を追加する受け皿となる `repos:`）、`mise.toml` の `[tools]`（prek と各モジュールが使う CLI の行）と `[settings]`。
- AskUser: なし（基盤のため選択肢なし）
- 生成（bootstrap 順序に注意）:
  - `mise.toml` の `[tools]` に CLI ツールを mise の aqua backend（`"aqua:owner/repo" = "x.y.z"`）で宣言する。このとき `[settings] locked` は**省略 or `false`** にしておく（`mise.lock` が無い状態で `locked=true` だと `mise install` が失敗する）。
  - `mise lock --platform linux-x64,macos-arm64` で `mise.lock` を生成してコミット（**手書き禁止**）→ そのうえで `[settings]` で `lockfile=true` / `locked=true` を有効化し、`mise install` が通ることを確認（= `mise-lock-pin`）。
  - `mise exec -- prek install --hook-type pre-commit --hook-type commit-msg --hook-type pre-push` で hook を有効化。**pre-commit を必ず含める**（pinact / ghalint / gitleaks / trivy / hadolint / pin-docker / check-hook-rev-sha / check-vocab-sync / check-pnpm-mise-sync は pre-commit ステージで動作するため、これを外すと `actions-sha-pin` / `hook-rev-pin` / `workflow-lint` / `secret-scan` / `docker-hardening` / `vocab-self-test` / `dependency-audit` のローカルフックが発火しない）。
- 注意: 基盤なしで「CI ジョブのみ」運用も可能だが、その場合ローカルフックは付かない（commit 前の早期検知が無くなる）。mise 未導入の開発機では各ローカル CLI hook は `command -v mise` で skip メッセージを出して commit はブロックしない（CI が強制する）。
- 検証: `mise install` が通る / `prek install` 後に hook が登録される
- GitHub 手動設定: なし
- 依存: なし
