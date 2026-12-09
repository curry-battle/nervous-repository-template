# 設計ドキュメント

概要は [README](../README.md)。ここでは設計判断と運用上の注意だけをまとめる。

## 思想

1. **語彙を 1 つに統一**：Conventional Commits の type を唯一の正とし、branch / commit / PR title / リリース分類を全部そこに揃える。
2. **機械で縛る**：規約は CI とローカルフック（prek）で強制。違反はマージ前に弾く。
3. **自動で安全に保つ**：リリースは規約から自動生成。外部 Actions は SHA 固定、依存更新は cooldown 付き。

**Squash マージ前提**。PR title = `main` コミット = リリースノートの 1 行になる。

## type 語彙（Single Source of Truth）

| type | CHANGELOG の章 | semver |
|---|---|---|
| `feat` | Features | minor |
| `fix` | Bug Fixes | patch |
| `perf` | Performance | —（次回 feat/fix に含む） |
| `refactor` | Refactoring | —（次回 feat/fix に含む） |
| `docs` / `test` / `build` / `ci` / `chore` / `revert` | Maintenance | —（次回 feat/fix に含む） |
| `feat!:` / `fix!:` / `BREAKING CHANGE:` footer | — | major |

- scope は任意で自由記述（`feat(api):` も可）。
- Release Please は `feat:` と `fix:`（と breaking change）のみでリリースをトリガーする。`docs:` / `refactor:` 等は次回の feat/fix リリース時に CHANGELOG にまとめて含まれる。
- **1.0.0 未満**（`bump-minor-pre-major` / `bump-patch-for-minor-pre-major` 有効時）：`feat` → patch、breaking → minor に読み替わる。1.0.0 到達後は上表どおり。
- **type 語彙を変えるときは 3 箇所すべて更新**：`release-please-config.json`(changelog-sections) ／ `commit-check.toml`(allow_commit_types / allow_branch_types) ／ `pr-validation.yml`(semantic-pull-request の types)。ツールごとに設定が独立しており DRY 化できないが、**prek hook（`scripts/check-vocab-sync.sh`、当該ファイルを編集した commit でのみ発火）が 3 箇所の一致を検証**するためドリフトは検知される（CI では回さない＝毎 PR 実行は過剰なため）。

## 仕組み

```
   branch           commit msg       PR title         (squash で main の commit)
   feat/xxx         feat: ...        feat: ...  ──► PR title がそのまま履歴に
      │                │                │
   commit-check     commit-check     semantic-pr     Release Please:
   pre-push hook    commit-msg hook  required         main の Conventional Commits を
   (prek, local)    (prek, local)    check            解析 → release PR / CHANGELOG / semver
```

- **commit-check**：branch 名は pre-push hook、commit message は commit-msg hook で検証（ともに prek、ローカルのみ）。CI では検証しない（branch 名は squash で main に残らずリリースノートにも影響しないため、CI で必須化するほどの保護対象ではない）。
- **Release Please**：分類キーは「コミットメッセージの type prefix」。main へのコミット履歴から Conventional Commits を解析し、release PR の作成・CHANGELOG 生成・semver 判定を自動で行う（ラベル不要）。

## リリースの流れ

1. Conventional な title の PR を `main` に **Squash** マージ
2. Release Please が push:main で **release PR** を作成/更新（CHANGELOG・version bump を含む）
3. release PR を **マージ** → GitHub Release と tag（`v$VERSION`）が作成される
4. release 作成を受けて同一ワークフロー内の **publish job** が起動（npm publish 等）

> `.release-please-manifest.json` が現在バージョンを保持する。初回は手動で設定する。

### GITHUB_TOKEN の制約と publish の統合

GITHUB_TOKEN で Release Please が作成した GitHub Release は `on: release` イベントを発火しない（GitHub の仕様: GITHUB_TOKEN 由来のイベントは別ワークフローをトリガーしない）。そのため publish は `release.yml` 内の後続 job として実装し、`release_created` output で制御する。GitHub App トークンを使えば別ワークフローへの分離も可能だが、単一ワークフロー構成の方がシンプル。

## サプライチェーン対策

### 依存更新（Renovate）

- **依存更新（`renovate.json5`）**：cooldown（`minimumReleaseAge: 7d` + `internalChecksFilter: strict`、major は 14d）／ `pinDigests` で Actions と hook を SHA 維持 ／ `automerge: false`（人がレビュー）／ 脆弱性のみ cooldown なしで早期取り込み。
- **Renovate は Mend ホスト型 App 前提**。`GITHUB_TOKEN` の self-hosted だと Renovate PR が CI を発火しない。
- **依存更新 PR ≒ 安全**：CI は依存の install/build/test をしない（hook は CI 非実行。mise で入れるのは `mise.lock` で固定した監査ツールのみ）。実行され得るのは `uses:` の Action のみで、cooldown、最小権限、secret なしで緩和済み。アプリコードを足して CI で依存を実行し始めたら別途要対策。

### 依存の監査（cargo-deny / trivy / pnpm audit）

依存の既知脆弱性・ライセンス・誤設定を検出する。**いずれも「依存コードをビルド/実行しない」**よう設計し、CI から PR の依存コードを走らせない原則（上記「依存更新 PR ≒ 安全」）を保つ。

- **Rust 依存の監査（cargo-deny）**：`Audit Rust deps (cargo-deny)` ジョブ（固定版を checksum 検証して実行）＋ pre-commit hook。`deny.toml` の advisories（RUSTSEC・unmaintained・yanked）／ licenses（permissive のみ allowlist）／ bans（複数版・wildcard）／ sources（crates.io のみ）を検査する。**`cargo metadata` のみ**を使い build script を走らせない。
- **ファイルシステムスキャン（trivy）**：`Scan filesystem (trivy)` ジョブ（固定版を checksum 検証 → `trivy fs --scanners vuln,misconfig .`）＋ pre-commit hook。lockfile / 設定ファイルの**静的スキャン**（`trivy image` ではないのでイメージのビルド・実行は不要）。
- **npm 依存の監査（pnpm audit）**：`Audit npm deps (pnpm audit)` ジョブ。pnpm は他の監査ツールと同じく mise 管理（`mise.toml` + `mise.lock` で version と checksum を固定。corepack は使わない＝PR の `packageManager` によって CI 実行時の pnpm が差し替えられるのを防ぐため）、`examples/docker-node` で `pnpm audit --audit-level high`。**install せず** lockfile を読んで registry の advisory API を問い合わせるだけ。
- **npm 側と Rust 側は守りの置き場所が違う（意図的な非対称）**：`pnpm audit` は**脆弱性（advisory）監査のみ**で、cargo-deny の licenses / bans 相当は持たない。npm 側の広い守りは代わりに**install 時**の `examples/docker-node/pnpm-workspace.yaml` に置いている（cooldown=`minimumReleaseAge`／非標準サブ依存ブロック=`blockExoticSubdeps`（sources 相当を部分カバー）／postinstall 等ライフサイクルスクリプトのブロック=`allowBuilds:{}`／lockfile 整合の fail-closed 検証=`verifyDepsBeforeRun:error`）。一方 Rust 側は cargo がライフサイクルスクリプトの概念が弱く install 時ハードニングが薄いぶん、**audit 時**の `deny.toml` で licenses（許可ライセンス外を CI fail）／ bans（複数版・wildcard）を強制する。結果として **npm 側にはライセンス強制と重複版 bans が無い**（必要なら license-checker 系の CI ステップや `pnpm dedupe --check` を足せる）。`vulnerabilities` は両者で対等。
- ghalint / gitleaks / cargo-deny / trivy / pnpm の 5 監査ツールと、ローカル開発用の prek / pinact を含めた計 7 ツールを mise で version と checksum を統一管理する（`mise.toml` + `mise.lock` が唯一の SoT）。backend は mise の aqua backend に統一し、asset 名とチェックサムの取得元として aqua registry の定義を使う。CI は `jdx/mise-action` で mise 自身を入れ（action は SHA pin、mise の版は `version:` で固定、バイナリは action が署名付きチェックサムで検証）、`mise install --locked` でツールを入れる。Renovate の mise manager が version 追従を担い、`mise.lock` の再生成（`MISE_SAFE=1` の `mise lock`）も同じ PR で行う（Renovate 側の mise が 2026.7.12 以降の場合）。再生成した `mise.lock` が正しいかは `mise-lock` ジョブが確かめる。**hadolint は mise の対象外**：CI は `hadolint/hadolint-action`（SHA pin）、ローカルは `.pre-commit-config.yaml` の remote hook（`rev` SHA pin）で取得・実行する。mise に載せると 2 経路で管理が分裂するため意図的に除外する。
- **pnpm の二重化（packageManager と mise.toml）**: pnpm は CI 監査用 (`mise.toml`) と Node example 自身のパッケージマネージャ宣言 (`examples/docker-node/package.json` の `packageManager`) の 2 系統に残る (別 consumer なので両方必要)。両者のドリフトは `scripts/check-pnpm-mise-sync.sh` (CI ジョブ `pnpm-mise-sync` + pre-commit hook) で検出して fail させる。

### CI ワークフローのハードニング

- **CI workflow**：checkout は `persist-credentials: false` ／ `contents: read` 起点、secret なし、`pull_request_target` 不使用 ／ 各ジョブに `timeout-minutes`。
- **workflow のセキュリティ lint（ghalint）**：`gha-lint` ジョブ（固定版を checksum 検証して実行）＋ pre-commit hook。permissions 最小化、`timeout-minutes` 必須、SHA 固定などのポリシーを強制（pinact と同じ作者で思想一致。pinact=pin / ghalint=lint）。
- **secret スキャン（gitleaks）**：`gitleaks` ジョブ（固定版を checksum 検証 → `gitleaks dir .` で作業ツリー全体）＋ pre-commit hook（commit 前に staged 差分を `gitleaks git --staged`）。ハードコードされた secret をマージ前と commit 前に検出。

### 外部依存の SHA と checksum 固定（4 経路）

- **外部依存の SHA と checksum の固定を CI で強制**（4 経路すべて）：

  | 経路 | pin する | 強制（CI ジョブ） |
  |---|---|---|
  | GitHub Actions (`uses:`) | pinact / Renovate(`pinGitHubActionDigests`) | `pin-actions`（pinact-action `fix:false`） |
  | pre-commit hook (`rev`) | 手動 / Renovate | `pin-hooks`（`rev` が 40 桁 SHA で、行末に `# frozen: <tag>` があり、そのタグの指すコミットと一致するか検証。一致の照合は `git ls-remote` を使うので CI だけで行い、prek hook は形だけ見る） |
  | mise 管理 CLI ツール | `mise lock --platform linux-x64,macos-arm64` → `mise.lock` | `mise-lock`（`MISE_SAFE=1` で `mise.lock` を消して作り直し、`git diff --exit-code` でコミット済みの内容と比べる。`mise lock --check` は version の整合性しか確認せず、URL / checksum の改ざんを検出できないため）／security-audit の各 job は信頼済み base の mise 設定でツールを入れる |
  | Docker ベースイメージ (`FROM`) | Renovate(`docker:pinDigests`) | `docker`（全 `FROM` が `@sha256:` か検証 + hadolint(recursive) + compose 構文） |

  検査ロジックは `scripts/check-*.sh` に集約し、CI と prek hook が同じ実装を共有する（挙動差や修正漏れの防止）。
- **固定できていない範囲（hadolint-action のベースイメージ）**：`hadolint/hadolint-action` は Docker コンテナの action で、action 側の Dockerfile がベースイメージをタグで参照している（v3.3.0 では `FROM ghcr.io/hadolint/hadolint:v2.14.0-debian`）。`uses:` を SHA で固定しても、このタグが付け替えられると CI で動く hadolint が変わる。`docker` ジョブの digest 検証はこのリポジトリの Dockerfile だけを対象にしており、action 側の Dockerfile は検証しない。GitHub Actions の workflow lockfile もコンテナイメージを対象にしないので、lockfile に移行してもこの範囲は残る。塞ぐなら hadolint-action をやめ、`hadolint/hadolint` のイメージを digest 付きで直接実行する。
- **`mise install` は CI でも実行する**：手動 `curl` + `sha256sum -c` の置換として `jdx/mise-action` で mise 自身を入れた上で `mise install --locked <tool>` する。`mise.toml` の `locked = true` により、`mise.lock` に URL とチェックサムの無いツールについてはインストールを失敗させる（fail-closed）。
- **trusted mise config（ハードニング）**：security-audit の各ジョブは、信頼済みの mise 設定（`pull_request` では base branch、`push: main` では HEAD の `mise.toml` / `mise.lock`）を workspace の外（`$RUNNER_TEMP/mise-trusted`）に取り出し、`mise -C` でそこを起点にツールを入れる。入れたツールは `mise exec` を通さず直接実行する。`jdx/mise-action` は cwd で `mise ls` / `mise env` を実行するので、checkout より前に置き、`env` / `export_path` / `add_shims_to_path` を false にして結果を後続 step に書き出させない。action はそれでも `MISE_TRUSTED_CONFIG_PATHS`（既定は workspace）を後続 step に書き出すため、step の `env` で workspace 外のパスを指定して workspace が信頼されるのを防ぐ。後続 step で workspace を cwd にして mise を呼ぶと PR head の設定が読まれるので、呼ばないこと。ツールを入れる step には、来歴検証の GitHub API が未認証の rate limit で落ちないよう、読み取り専用の `MISE_GITHUB_TOKEN`（`github.token`）を渡す。これで PR head の `mise.toml` / `mise.lock` に加え、`.mise.toml` や `.config/mise.toml` のような別名の設定ファイルもどの mise コマンドにも読まれないため、PR 側でツールを攻撃者バイナリに差し替えられたり、mise の設定経由でコードを実行されたりする経路を断つ。`push: main` では信頼済み main の設定を使うので、ツール bump の post-merge 実機検証として機能する。
- **mise-lock ジョブは PR head の設定を `MISE_SAFE=1` で検証する**：`MISE_SAFE=1` はジョブ全体に付け、`jdx/mise-action` の step も含むすべての mise コマンドに効かせる。safe mode の mise は、project 設定の `exec()` テンプレート、hooks、tasks、`_.source` を拒否し、`[env]` と `[settings]` を無視する。lock の作り直しはチェックサムの解決と来歴検証のために配布ファイルをダウンロードするだけでツールを実行しないので、PR head の設定をそのまま検証してよい。
- **trust model（正直版・必ず読む）**：`pull_request` の CI は **PR head の workflow / local action 定義で走る**。trusted config / guard step を含む `security-audit.yml` 自体も PR が改変できるため、**PR run は advisory** と位置付ける。advisory でも価値は残る—secret 不付与・`GITHUB_TOKEN` は read-only・public source のみで blast radius を限定する。merge は **CODEOWNERS（`mise.toml` / `mise.lock` / `.github/workflows/` / `.github/actions/`） + branch protection の "Require review from Code Owners"** が authoritative なゲート。`push: main` の run は信頼済み main で走るため、ツール bump の **authoritative な post-merge 検証**を担う。
- **trusted config の取り出しを local composite action に括り出さない理由**：この step は『PR head の mise 設定を信用しない』ためのもの。そのロジックを PR head から `uses:` で読まれる local action に置くと、PR 側でその action ファイルを書き換えるだけで取り出しを no-op 化できる（trust boundary が壊れる）。よって `security-audit.yml` の 5 ジョブに inline で重複させ、同期コメントで保守する。
- **`CODEOWNERS` で mise 設定 / CI workflow / local action 変更を maintainer レビュー必須に**：`mise.toml` / `mise.lock` / `.github/workflows/` / `.github/actions/` を `.github/CODEOWNERS` 対象にする。default branch の branch protection で "Require review from Code Owners" を ON にしないと無効になる点に注意（hard 条件）。
- **mise 自身のバージョン更新**：CI で使う mise のバージョンは、`security-audit.yml` の 5 ジョブと `pr-validation.yml` の `mise-lock` ジョブにある `jdx/mise-action` の `version:` に書く。この入力は Renovate の github-actions manager が `jdx/mise` として追従し、6 箇所をまとめて上げる。mise のバージョンが変わると `mise.lock` の形式（`lockfile_version`）も変わりうるので、その PR で `mise-lock` ジョブが fail したら、新しいバージョンの mise で `mise.lock` を作り直してコミットする。
### 手動での補強（推奨）

- **（推奨・補強・要手動）GitHub 純正 [Enforce SHA pinning](https://github.blog/changelog/2025-08-15-github-actions-policy-now-supports-blocking-and-sha-pinning-actions/)**：org/repo の allowed actions ポリシーで有効化すると、未 pin の action を含む workflow を **実行時にブロック**（迂回不可）。リポ外設定なので**手動で有効化する**:
  - Repo: Settings → Actions → General → Allowed actions の下の「Require actions to be pinned to a full-length commit SHA」を ON
  - Org: Organization Settings → Actions → Policies で同様に ON（配下リポへ一括適用）
  - 「弾く」だけで pin はしない（tag→SHA 変換は pinact/Renovate）。reusable workflow は tag 参照のまま許容される点に注意。
- **（推奨・要手動・ワンショット）[StepSecurity secure-repo](https://app.stepsecurity.io/securerepo) で一度監査**：push 後に対象リポを通すと、未ハードニング箇所（未 pin action や過剰権限など）を検出し修正 PR を提案。本テンプレは既に大半を満たすため、主に取りこぼし確認用。

## 運用上の注意

- Release Please は `feat:` と `fix:`（と breaking change）のみでリリースをトリガーする。`docs:` / `refactor:` 等だけのコミットが続いてもリリースは作られず、次の feat/fix 時に CHANGELOG にまとめて含まれる。
- `release-please-config.json` の `release-type` はテンプレート利用先のプロジェクト種別に合わせて差し替える（`node` / `python` / `rust` 等）。テンプレート本体は `simple`（`version.txt` と CHANGELOG.md を管理）。
- `.release-please-manifest.json` は Release Please が release PR で自動更新する。手動編集は初期バージョン設定時のみ。
- **release PR と branch protection の注意**：GITHUB_TOKEN で作成された release PR は `on: pull_request` ワークフローを発火しない（`on: release` と同じ GitHub の仕様）。required status check を設定している場合、release PR の check が "expected" のまま残りマージ不能になる。対策: (1) release PR の check を exempt にする、(2) GitHub App / PAT トークンで release PR を作成する、(3) release PR を手動 close → reopen して CI を発火させる。

## ファイル一覧

| ファイル | 役割 |
|---|---|
| `release-please-config.json` | Release Please の設定（release-type / changelog-sections）。テンプレートでは `simple`、利用先で `node` / `python` / `rust` 等に差し替える |
| `.release-please-manifest.json` | 現在バージョンの記録。Release Please が release PR で自動更新 |
| `.github/workflows/release.yml` | push:main で Release Please を実行し release PR を管理。release 作成後に publish job を起動 |
| `.github/workflows/pr-validation.yml` | PR の必須チェック（PR title / Actions・hook の pin 検証 / mise.lock 整合 / pnpm-mise-sync / Docker 検証）。mise で入れたツールを実行する 5 ジョブは `security-audit.yml` に分離。branch 名チェックは廃止済み |
| `.github/workflows/security-audit.yml` | ツール実行の 5 ジョブ（gha-lint / gitleaks / cargo-deny / trivy / pnpm-audit）。信頼済みの mise 設定でツールを入れてツール差し替えを防ぎ、`push: main` でも実行して bump の post-merge 検証を行う |
| `renovate.json5` | 依存更新（cooldown + digest 固定） |
| `commit-check.toml` | commit / branch の規則 |
| `.pre-commit-config.yaml` | prek フック（commit-check + pinact、`rev` も SHA 固定） |
| `mise.toml` / `mise.lock` | CI/ローカル共通の CLI ツール（prek / pinact / ghalint / gitleaks / cargo-deny / trivy / pnpm）の version・checksum 固定の唯一の SoT。hadolint は `.pre-commit-config.yaml` の remote hook (SHA-pinned rev) で取得し mise には載せない |
| `.github/CODEOWNERS` | `mise.toml` / `mise.lock` / `.github/workflows/` / `.github/actions/` を maintainer レビュー対象に（branch protection の "Require review from Code Owners" と併用。CI/provisioning と guard を変える PR を maintainer ゲートに通す） |
| `scripts/check-*.sh` | CI と prek が共有する検査（hook rev / Docker digest / pnpm-mise sync / vocab sync の静的検証） |
| `examples/docker-node/` | サンプル（Node + pnpm + TypeScript。`pnpm-lock.yaml`・`packageManager` 固定（Docker では `COREPACK_VERSION` で固定した corepack を npm からインストールして有効化）、`pnpm-workspace.yaml` で supply-chain 設定、multi-stage(tsc build) + digest 固定 Dockerfile + compose）。`docker` / `pnpm audit` ジョブの検証対象。README あり |
| `examples/docker-rust/` | サンプル（Docker + Rust。`Cargo.lock` 固定、`cargo build --locked --frozen`、`deny.toml`(cargo-deny)、multi-stage(cargo fetch→offline build→distroless) + digest 固定 Dockerfile + compose）。`docker` / `cargo-deny` / `trivy` ジョブの検証対象。README あり |

## 参考

[Release Please](https://github.com/googleapis/release-please) ／ [release-please-action](https://github.com/googleapis/release-please-action) ／ [commit-check](https://github.com/commit-check/commit-check) ／ [action-semantic-pull-request](https://github.com/amannn/action-semantic-pull-request) ／ [pinact](https://github.com/suzuki-shunsuke/pinact) ／ [Renovate](https://docs.renovatebot.com/)（[cooldown](https://docs.renovatebot.com/key-concepts/minimum-release-age/)）／ [mise](https://mise.jdx.dev/) ／ [prek](https://github.com/j178/prek) ／ [Conventional Commits](https://www.conventionalcommits.org/) ／ [Conventional Branch](https://conventional-branch.github.io/)
