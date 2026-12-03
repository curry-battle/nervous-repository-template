# サンプル Dockerfile（pnpm + TypeScript / multi-stage / 実アプリに差し替える前提）。
# ベースイメージは tag + full digest で固定（CI の pin-docker が強制 / Renovate が digest を更新）。
FROM node:26.14.0-alpine@sha256:0b8e30cad39525bc7475b098af04fae90f37a981945a51bc129288087ec9129f AS base
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT=0
# Node 25 以降の公式イメージには corepack が同梱されていないため、バージョンを固定して npm からインストールする。
# corepack は package.json の packageManager に指定した pnpm を、署名を検証してから有効化する。
# renovate: datasource=npm depName=corepack
ARG COREPACK_VERSION=0.36.0
RUN npm install -g "corepack@${COREPACK_VERSION}" && corepack enable
WORKDIR /app

# 本番依存だけを解決（runtime 用の node_modules）。store は BuildKit cache mount で共有。
FROM base AS prod-deps
# fetch 前に package.json も COPY する（corepack が packageManager の固定版 pnpm を使うため。
# pnpm fetch 自体は lockfile ベース）。.npmrc=レジストリ(Takumi Guard)、pnpm-workspace.yaml=supply-chain 設定。
COPY pnpm-lock.yaml package.json pnpm-workspace.yaml .npmrc ./
# fetch（store 充填）→ offline install を 1 RUN に統合（package.json を fetch 前に置いたため
# 両者の間に COPY が無く、分けると hadolint DL3059＝連続 RUN になる）。
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
    pnpm fetch --prod && pnpm install --prod --offline --frozen-lockfile

# dev 依存込みで TypeScript をコンパイル
FROM base AS build
COPY pnpm-lock.yaml package.json pnpm-workspace.yaml .npmrc ./
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm fetch
COPY tsconfig.json server.ts ./
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --offline --frozen-lockfile
RUN pnpm run build

FROM base AS runtime
ENV NODE_ENV=production
COPY --from=prod-deps /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
# 非 root で実行（node イメージ同梱の node ユーザ）
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD node -e "fetch('http://localhost:3000/healthz').then(r => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"
CMD ["node", "dist/server.js"]
