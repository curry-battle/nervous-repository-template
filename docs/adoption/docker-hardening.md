# docker-hardening（Docker ベストプラクティス + digest 固定）

- 参照: `examples/docker-node/*`(サンプル)、`docker`ジョブ、`scripts/check-docker-digests.sh`、`.pre-commit-config.yaml`(pin-docker / hadolint)、`renovate.json5`(`docker:pinDigests`)
- 抜き出すもの: `pr-validation.yml` の `docker` ジョブ + `scripts/check-docker-digests.sh` + `.pre-commit-config.yaml` の pin-docker hook と hadolint hook（ローカルの Dockerfile lint 用） + `mise.toml` の `aqua:hadolint/hadolint` 行 + `renovate.json5` の `docker:pinDigests`。サンプルが要るなら `examples/docker-node/`（Node + pnpm）を。
- AskUser:
  - **Dockerfile 状況**: 既存 Dockerfile を硬化対象 / Dockerfile なしのため不採用
  - **サンプルごと入れる / チェックだけ入れる**
  - パッケージマネージャ / 言語（pnpm/TS 等）
- 生成:
  - base image の digest を対象環境で解決し、`docker buildx imagetools inspect <image:tag>` で得た `@sha256:...` を `FROM` に書く（コピー禁止）。
  - Node サンプルを使うなら `pnpm-lock.yaml` を再生成: `mise exec -- pnpm install --lockfile-only`（corepack 不使用＝mise 管理の pnpm を使う）。
- 注意: hadolint の lint と digest 検証は対象リポの Dockerfile 構成に合わせてパスを調整する。Node サンプルの Dockerfile では、Node 25 以降の公式イメージに corepack が同梱されていないため、`ARG COREPACK_VERSION`（`# renovate:` コメント付き）で固定した corepack を npm からインストールしている。この ARG を Renovate で追従させるなら `renovate.json5` の `customManagers:dockerfileVersions` も抜き出す。監査ジョブ（`dependency-audit`）との対応: `docker-node` は pnpm audit と trivy（fs スキャン）。どちらも依存をビルド/実行しない静的監査。
- 検証: `bash scripts/check-docker-digests.sh` / `docker build -f examples/docker-node/Dockerfile examples/docker-node` + 起動 + healthcheck / `docker compose -f examples/docker-node/docker-compose.yml config -q`
- GitHub 手動設定: `docker` ジョブを `main` の Branch protection で required check 化（任意・運用次第）
- 依存: `foundation`（prek hook 利用時）
