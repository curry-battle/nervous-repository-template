# sample-node-app

テンプレートに含まれる **サンプル**。Docker / pnpm まわりのベストプラクティスとチェック対象の見本です。
実プロジェクトでは中身を差し替えてください（不要なら丸ごと削除可）。

## 構成

| ファイル | 役割 |
|---|---|
| `server.ts` | 依存ゼロの最小 HTTP サーバ（`/healthz` を返す。TypeScript） |
| `tsconfig.json` | TypeScript 設定（`strict`、`tsc` で `dist/` に出力） |
| `package.json` | `packageManager` で pnpm を固定 / devDeps に typescript・@types/node |
| `pnpm-lock.yaml` | 依存の固定（integrity）。`--frozen-lockfile` で厳格インストール |
| `pnpm-workspace.yaml` | pnpm のサプライチェーン設定（下記） |
| `.npmrc` | レジストリを Takumi Guard（`https://npm.flatt.tech`）に向ける（悪性パッケージをレジストリ段でブロック）。トークンは env 経由・直書き禁止 |
| `Dockerfile` | multi-stage（prod-deps + tsc build + runtime）/ digest 固定 / 非 root / healthcheck。`pnpm fetch` 前に `.npmrc` を COPY。Node 25 以降の公式イメージには corepack が同梱されていないため、`COREPACK_VERSION` で固定した corepack を npm からインストールし、`packageManager` で指定された pnpm を有効化する |
| `docker-compose.yml` | 上記をビルドして起動する最小構成 |

## 使い方

Node 26 以降を使用します。
pnpm はリポジトリ直下の `mise.toml` でバージョンを固定したものを使用します（`packageManager` と同じバージョンに保たれています）。

```bash
mise exec -- pnpm install         # pnpm-lock.yaml に従って導入
mise exec -- pnpm run typecheck   # 型チェック（tsc --noEmit）
mise exec -- pnpm run build       # tsc で dist/ に出力
mise exec -- pnpm start           # node dist/server.js（http://localhost:3000、/healthz）

# Docker（multi-stage で build まで実行）
docker compose up --build
```

## サプライチェーン対策（`pnpm-workspace.yaml`）

pnpm 11 の既定を踏まえつつ、意図を明示しています。

- **`minimumReleaseAge: 10080`**（分＝7日）：公開から 7 日経たない新規バージョンは解決しない（cooldown）。`renovate.json5` の `minimumReleaseAge: 7 days` と揃え、同じ思想をインストール時にも効かせる。緊急時は `minimumReleaseAgeExclude` で個別除外。
- **`blockExoticSubdeps: true`**：非標準なサブ依存をブロック。
- **`allowBuilds: {}`**：依存のライフサイクルスクリプト（postinstall 等）は既定でブロック。実行を許可するパッケージのみ allowlist に明示する。
- **`verifyDepsBeforeRun: error`**：スクリプト実行前に `node_modules` と lockfile の整合を検証し、ズレていれば**失敗させる**（fail-closed。`install` だと自動で入れ直してしまう）。

## このサンプルに効くチェック

リポジトリ共通の CI とローカル prek hook で検証されます。

- `hadolint`：Dockerfile lint（CI の `docker` ジョブ、prek hook）
- `pin-docker`：全 `FROM` が `@sha256:` で digest 固定されているか（CI の `docker` ジョブ、prek hook）
- `docker compose config`：compose 構文（CI の `docker` ジョブ）
- `check-pnpm-mise-sync`：`packageManager` と `mise.toml` の pnpm のバージョンが一致しているか（CI の `pnpm-mise-sync` ジョブ、prek hook）
- `pnpm audit`：npm 依存の既知の脆弱性（CI の `pnpm-audit` ジョブ）
- `trivy`：依存の脆弱性と設定ファイルの誤設定（CI の `trivy` ジョブ、prek hook）
- Renovate（`docker:pinDigests` / npm manager / `customManagers:dockerfileVersions`）：ベースイメージの digest、`pnpm-lock.yaml` / `packageManager`、Dockerfile の `COREPACK_VERSION` を更新

詳細は [../../docs/design.md](../../docs/design.md) を参照。
