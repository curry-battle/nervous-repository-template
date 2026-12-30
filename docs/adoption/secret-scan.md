# secret-scan（secret スキャン: gitleaks）

- 参照: `security-audit.yml`(gitleaks ジョブ)、`.pre-commit-config.yaml`、`mise.toml`
- 抜き出すもの: `security-audit.yml` の `gitleaks` ジョブ（trusted config step 込み）+ `.pre-commit-config.yaml` の gitleaks（pre-commit）と gitleaks-push（pre-push）のローカル hook + `mise.toml` の `aqua:gitleaks/gitleaks` 行。
- AskUser:
  - **`.gitleaks.toml`(allowlist) の扱い**: 使う / 使わない / 初回スキャンで誤検知が出たら作る
- 生成: なし
- 注意:
  - 導入時に **一度 `mise exec -- gitleaks dir .`（作業ツリー）と `mise exec -- gitleaks git`（全履歴）を実行して誤検知を確認**（lockfile のハッシュ等）。
  - 誤検知が出たら allowlist を作る。
  - CI の `gitleaks dir .` は作業ツリーしか見ない。
  - commit 時の検査を経ずにコミットされ、後のコミットで消された secret を検出できるのは gitleaks-push だけなので、省かないこと。
  - gitleaks-push は `prek install` に `--hook-type pre-push` を含めないと動作しない。
- 検証: `mise exec -- gitleaks dir .` と `mise exec -- gitleaks git`（誤検知確認）／ダミーの secret を `--no-verify` で commit し、push が gitleaks-push で止まること（負例。誤って公開しないよう、push 先はローカルの bare リポジトリにする）
- GitHub 手動設定: `gitleaks` ジョブを `main` の Branch protection で required check 化（任意・運用次第）
- 依存: `foundation`
