# Tooling: mise / prek / lockfile

## CLI ツールは mise 経由で実行

直接 `pinact` / `ghalint` / `gitleaks` / `trivy` / `pnpm` / `hadolint` を呼ばない。**`mise exec -- <tool>` を経由**する。

理由: mise が `mise.lock` で固定した version とバイナリ checksum を強制するため（`mise.toml` の `locked = true`）。直接呼ぶと PATH 上の別 version を踏みうる。

| 用途 | コマンド |
|---|---|
| Actions の SHA pin | `mise exec -- pinact run` (`--check` で検証) |
| Workflow lint | `mise exec -- ghalint run` |
| Secret スキャン | `mise exec -- gitleaks dir .` |
| FS 監査 | `mise exec -- trivy fs --scanners vuln,misconfig` |
| npm 依存監査 | `mise exec -- pnpm audit --audit-level high` |
| Dockerfile lint | `mise exec -- hadolint <Dockerfile>` |

### 例外: CI の security-audit.yml

`security-audit.yml` の各ジョブは `mise exec` を使わず、信頼済みの mise 設定（`$RUNNER_TEMP/mise-trusted`）で入れたツールを直接実行する。
workspace で `mise exec` すると PR head の `mise.toml` が読まれ、ツールの差し替えや設定経由で任意のコードが実行される恐れがあるためである。
`mise exec` に書き換えないこと。

### 例外: hadolint

hadolint は CI とローカルで経路が分かれる。
- CI: `hadolint/hadolint-action`（SHA pin 済み）
- ローカル: mise で入れた hadolint を `.pre-commit-config.yaml` の local hook から `mise exec -- hadolint` で呼ぶ

hadolint 公式の remote hook（`id: hadolint`）に戻さないこと。`language: system` で PATH 上の hadolint を呼ぶだけで、バイナリを取得しない。


## lockfile / checksum は生成コマンドで（手書き禁止）

別環境からのコピーも禁止。**対象環境で生成**する。

| ファイル | 生成コマンド |
|---|---|
| `mise.lock` | `mise lock --platform linux-x64,macos-arm64`（既存エントリは引き継がれるので、作り直すときは先に `mise.lock` を消す） |
| `pnpm-lock.yaml` | `mise exec -- pnpm install --lockfile-only`（`examples/docker-node` で実行） |
| workflow の SHA | `mise exec -- pinact run`（全 `uses:` を full SHA に書き換え） |
| Docker base image digest | `docker buildx imagetools inspect <image:tag>` で `@sha256:...` を取得して `FROM` に書く |

`mise lock` は lock 時に GitHub の artifact attestation（provenance）も検証する。  
macOS の Homebrew 版の mise は、2026.12.2 より前のバージョンではこの検証に失敗するか、警告だけ出して検証をスキップする（jdx/mise#16409）。  
2026.12.2 以降を使う。
