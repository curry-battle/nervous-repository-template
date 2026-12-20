# dependency-audit（依存監査: trivy / pnpm audit）

- 参照: `security-audit.yml`(trivy / pnpm-audit ジョブ)、`pr-validation.yml`(pnpm-mise-sync ジョブ)、`.pre-commit-config.yaml`(trivy / check-pnpm-mise-sync hook)、`mise.toml`(trivy / pnpm)、`scripts/check-pnpm-mise-sync.sh`、`examples/docker-node/pnpm-workspace.yaml`
- 抜き出すもの: **監査したい対象のぶんだけ**（独立に選べる）:
  - **FS / コンテナ（trivy）**: `security-audit.yml` の `trivy` ジョブ（trusted config step 込み）+ `.pre-commit-config.yaml` の trivy hook + `mise.toml` の `aqua:aquasecurity/trivy` 行。
  - **npm（pnpm audit）**: `security-audit.yml` の `pnpm-audit` ジョブ（trusted config step 込み）+ `mise.toml` の `aqua:pnpm/pnpm` 行 + `pr-validation.yml` の `pnpm-mise-sync` ジョブ + `scripts/check-pnpm-mise-sync.sh` + `.pre-commit-config.yaml` の check-pnpm-mise-sync hook + `examples/docker-node/pnpm-workspace.yaml`。
- AskUser:
  - **監査する対象**（multiSelect）: npm(pnpm audit) / FS(trivy)
  - **trivy の severity 閾値**（`HIGH,CRITICAL` 等。緩いと低重大度で CI が flaky になる）
  - **required check 化**するか
- 生成（コピー禁止・対象環境で解決）:
  - `mise.toml` に対象ツールを追加して `mise lock --platform linux-x64,macos-arm64` で `mise.lock` を再生成する（version と checksum はここに集約）。
- 注意:
  - **どちらも「依存コードをビルド/実行しない」静的監査**（trivy=`fs`（`image` ではない）/ pnpm audit=install せず lockfile + advisory API）。CI で PR の依存を走らせない原則を保つ。
  - **pnpm audit は脆弱性監査のみ**で、ライセンスの強制と重複版の禁止は行わない。npm 側の広い守りは `pnpm-workspace.yaml`（cooldown / postinstall ブロック=`allowBuilds:{}` / `verifyDepsBeforeRun`）側に置く。
  - **pnpm は mise 管理の release tarball を使う**（corepack 不使用＝PR の `packageManager` によって CI 実行時の pnpm が差し替えられるのを防ぐため）。`mise.toml` の `aqua:pnpm/pnpm` と `examples/docker-node/package.json` の `packageManager` は参照元が別であるため両方に残すが、ドリフトは `check-pnpm-mise-sync.sh` で検出する。
- 検証: `mise exec -- trivy fs --scanners vuln,misconfig --severity HIGH,CRITICAL --exit-code 1 .`（CI と同じ条件。`--exit-code 1` がないと検出しても終了コード 0 になる） / `mise exec -- pnpm audit --audit-level high` が通る（**負例**＝既知脆弱性で fail することも確認）／`bash scripts/check-pnpm-mise-sync.sh` で版同期
- GitHub 手動設定: 各 CI チェック（`Scan filesystem (trivy)` / `Audit npm deps (pnpm audit)` / `Verify pnpm packageManager == mise.toml`）を `main` の Branch protection で required check 化（任意・運用次第）
- 依存: `foundation`（prek hook 利用時）、`docker-hardening`（example を使うなら）
