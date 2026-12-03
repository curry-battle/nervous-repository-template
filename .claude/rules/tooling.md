# Tooling: mise / prek / lockfile

## CLI ツールは mise 経由で実行

直接 `pinact` / `ghalint` / `gitleaks` / `cargo-deny` / `trivy` / `pnpm` を呼ばない。**`mise exec -- <tool>` を経由**する。

理由: mise が `mise.lock` で固定した version とバイナリ checksum を強制するため（`mise.toml` の `locked = true`）。直接呼ぶと PATH 上の別 version を踏みうる。

| 用途 | コマンド |
|---|---|
| Actions の SHA pin | `mise exec -- pinact run` (`--check` で検証) |
| Workflow lint | `mise exec -- ghalint run` |
| Secret スキャン | `mise exec -- gitleaks dir .` |
| Rust 依存監査 | `mise exec -- cargo-deny check` |
| FS 監査 | `mise exec -- trivy fs --scanners vuln,misconfig` |
| npm 依存監査 | `mise exec -- pnpm audit --audit-level high` |

### 例外: CI の security-audit.yml

`security-audit.yml` の各ジョブは `mise exec` を使わず、信頼済みの mise 設定（`$RUNNER_TEMP/mise-trusted`）で入れたツールを直接実行する。
workspace で `mise exec` すると PR head の `mise.toml` が読まれ、ツールの差し替えや設定経由で任意のコードが実行される恐れがあるためである。
`mise exec` に書き換えないこと。

### 例外: hadolint

hadolint は mise に載せていない。pre-commit の remote hook と mise の 2 経路で同じツールを管理しないため。
- CI: `hadolint/hadolint-action`（SHA pin 済み）
- ローカル: `.pre-commit-config.yaml` の remote hook（rev を SHA pin）


## lockfile / checksum は生成コマンドで（手書き禁止）

別環境からのコピーも禁止。**対象環境で生成**する。

| ファイル | 生成コマンド |
|---|---|
| `mise.lock` | `mise lock --platform linux-x64,macos-arm64`（既存エントリは引き継がれるので、作り直すときは先に `mise.lock` を消す） |
| `pnpm-lock.yaml` | `mise exec -- pnpm install --lockfile-only`（`examples/docker-node` で実行） |
| `Cargo.lock` | `cargo generate-lockfile` |
| workflow の SHA | `mise exec -- pinact run`（全 `uses:` を full SHA に書き換え） |
| Docker base image digest | `docker buildx imagetools inspect <image:tag>` で `@sha256:...` を取得して `FROM` に書く |

`mise lock` は lock 時に GitHub の artifact attestation（provenance）も検証する。Homebrew 版の mise は macOS で sigstore の TUF 取得に失敗することがある（jdx/mise#16409）。その場合は mise 公式のリリースバイナリで実行する。
