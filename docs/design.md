# 設計ドキュメント

概要は [README](../README.md)。ここでは設計判断と運用上の注意だけをまとめる。

## 思想

1. **語彙を 1 つに統一**：Conventional Commits の type を唯一の正とし、commit / PR title / リリース分類を全部そこに揃える。branch 名は揃えない（squash で main に残らないため検証しない）。
2. **機械で縛る**：規約は CI とローカルフック（prek）で強制。違反はマージ前に弾く。
3. **自動で安全に保つ**：リリースは規約から自動生成。外部 Actions は SHA 固定、依存更新は cooldown 付き。

**Squash マージ前提**。PR title = `main` コミット = リリースノートの 1 行になる。

## type 語彙（Single Source of Truth）

| type | CHANGELOG の章 | semver |
|---|---|---|
| `feat` | Features | minor |
| `fix` | Bug Fixes | patch |
| `perf` | Performance | patch |
| `refactor` | Refactoring | patch |
| `docs` / `test` / `build` / `ci` / `chore` / `revert` | Maintenance | patch |
| `feat!:` / `fix!:` / `BREAKING CHANGE:` footer | — | major |

- scope は任意で自由記述（`feat(api):` も可）。
- Release Please は、CHANGELOG に載るコミットが 1 つでもあれば release PR を作る。
  - `changelog-sections` に全 type を載せているので、`docs:` や `chore:` のコミットだけでも patch の release PR が作られる。
- **1.0.0 未満**（`bump-minor-pre-major` / `bump-patch-for-minor-pre-major` 有効時）：`feat` → patch、breaking → minor に読み替わる。1.0.0 到達後は上表どおり。
- **type 語彙を変えるときは 3 箇所すべて更新**：`release-please-config.json`(changelog-sections) ／ `.pre-commit-config.yaml`(conventional-pre-commit の args) ／ `pr-validation.yml`(semantic-pull-request の types)。ツールごとに設定が独立しており DRY 化できないが、**prek hook（`scripts/check-vocab-sync.sh`、当該ファイルを編集した commit でのみ発火）が 3 箇所の一致を検証**するためドリフトは検知される（CI では回さない＝毎 PR 実行は過剰なため）。

## 仕組み

```
   commit msg              PR title         (squash で main の commit)
   feat: ...               feat: ...  ──► PR title がそのまま履歴に
      │                       │
   conventional-pre-commit semantic-pr     Release Please:
   commit-msg hook         required         main の Conventional Commits を
   (prek, local)           check            解析 → release PR / CHANGELOG / semver
```

- **conventional-pre-commit**：commit message を commit-msg hook で検証する（prek、ローカルのみ）。CI では検証しない（squash で main に残るのは PR title なので、CI では PR title を検証する）。
- **branch 名は検証しない**：squash で main に残らず、リリースノートにも影響しないため。
- **Release Please**：分類キーは「コミットメッセージの type prefix」。main へのコミット履歴から Conventional Commits を解析し、release PR の作成・CHANGELOG 生成・semver 判定を自動で行う（ラベル不要）。

## リリースの流れ

1. Conventional な title の PR を `main` に **Squash** マージ
2. Release Please が push:main で **release PR** を作成/更新（CHANGELOG・version bump を含む）
3. release PR を **マージ** → GitHub Release と tag（`v$VERSION`）が作成される
4. release 作成を受けて同一ワークフロー内の **publish job** が起動（npm publish 等）

> `.release-please-manifest.json` が現在バージョンを保持する。初回は手動で設定する。

### GITHUB_TOKEN の制約と publish の統合

GITHUB_TOKEN で Release Please が作成した GitHub Release は `on: release` イベントを発火しない（GitHub の仕様: GITHUB_TOKEN 由来のイベントは、一部の例外を除いて別ワークフローをトリガーしない）。そのため publish は `release.yml` 内の後続 job として実装し、`release_created` output で制御する。GitHub App トークンを使えば別ワークフローへの分離も可能だが、単一ワークフロー構成の方がシンプル。

## サプライチェーン対策

### 依存更新（Renovate）

- **依存更新（`renovate.json5`）**：cooldown（`minimumReleaseAge: 7d` + `internalChecksFilter: strict`、major は 14d）／ `pinDigests` で Actions と hook を SHA 維持 ／ `automerge: false`（人がレビュー）／ 脆弱性のみ cooldown なしで早期取り込み。
- **Renovate は Mend ホスト型 App 前提**。self-hosted で `GITHUB_TOKEN` を使うと、Renovate PR の CI が承認待ちになり、自動では始まらない。
- **依存更新 PR ≒ 安全**：CI は依存の install/build/test をしない（hook は CI 非実行。mise で入れるのは `mise.lock` で固定した監査ツールのみ）。実行され得るのは `uses:` の Action のみで、cooldown、最小権限、secret なしで緩和済み。アプリコードを足して CI で依存を実行し始めたら別途要対策。

### 依存の監査（trivy / pnpm audit）

依存の既知脆弱性・誤設定を検出する。**いずれも「依存コードをビルド/実行しない」**よう設計し、CI から PR の依存コードを走らせない原則（上記「依存更新 PR ≒ 安全」）を保つ。

- **ファイルシステムスキャン（trivy）**：`Scan filesystem (trivy)` ジョブ（固定版を checksum 検証 → `trivy fs --scanners vuln,misconfig .`）＋ pre-commit hook。lockfile / 設定ファイルの**静的スキャン**（`trivy image` ではないのでイメージのビルド・実行は不要）。
- **npm 依存の監査（pnpm audit）**：`Audit npm deps (pnpm audit)` ジョブ。pnpm は他の監査ツールと同じく mise 管理（`mise.toml` + `mise.lock` で version と checksum を固定。corepack は使わない＝PR の `packageManager` によって CI 実行時の pnpm が差し替えられるのを防ぐため）、`examples/docker-node` で `pnpm audit --audit-level high`。**install せず** lockfile を読んで registry の advisory API を問い合わせるだけ。
- **npm 側の守りは install 時に置く**：`pnpm audit` は**脆弱性（advisory）監査のみ**を行う。npm 側の広い守りは**install 時**の `examples/docker-node/pnpm-workspace.yaml` に置いている（cooldown=`minimumReleaseAge`／非標準サブ依存ブロック=`blockExoticSubdeps`／postinstall 等ライフサイクルスクリプトのブロック=`allowBuilds:{}`／lockfile 整合の fail-closed 検証=`verifyDepsBeforeRun:error`）。**ライセンスの強制と重複版の禁止は行わない**（必要なら license-checker 系の CI ステップや `pnpm dedupe --check` を足せる）。
- ghalint / gitleaks / trivy / pnpm の 4 監査ツールと、ローカル開発用の prek / pinact / hadolint を含めた計 7 ツールを mise で version と checksum を統一管理する（`mise.toml` + `mise.lock` が唯一の SoT）。backend は mise の aqua backend に統一し、asset 名とチェックサムの取得元として aqua registry の定義を使う。CI は `jdx/mise-action` で mise 自身を入れ（action は SHA pin、mise の版は `version:` で固定、バイナリは action が署名付きチェックサムで検証）、`mise install --locked` でツールを入れる。Renovate の mise manager が version 追従を担い、`mise.lock` の再生成（`MISE_SAFE=1` の `mise lock`）も同じ PR で行う（Renovate 側の mise が 2026.7.12 以降の場合）。再生成した `mise.lock` が正しいかは `mise-lock` ジョブが確かめる。**hadolint は CI だけ別経路**：CI は `hadolint/hadolint-action`（SHA pin）で実行し、mise の hadolint はローカルの pre-commit hook だけが使う。hadolint 公式の remote hook（`id: hadolint`）は `language: system` で PATH 上の hadolint を呼ぶだけでバイナリを取得しないため、ローカルは mise で version と checksum を固定する。CI とローカルの版は Renovate が別々の PR で上げるので、一時的にずれることがある。
- **pnpm の二重化（packageManager と mise.toml）**: pnpm は CI 監査用 (`mise.toml`) と Node example 自身のパッケージマネージャ宣言 (`examples/docker-node/package.json` の `packageManager`) の 2 系統に残る (別 consumer なので両方必要)。両者のドリフトは `scripts/check-pnpm-mise-sync.sh` (CI ジョブ `pnpm-mise-sync` + pre-commit hook) で検出して fail させる。

### CI ワークフローのハードニング

- **CI workflow**：checkout は `persist-credentials: false` ／ `contents: read` 起点、secret なし、`pull_request_target` 不使用 ／ 各ジョブに `timeout-minutes`。
- **workflow のセキュリティ lint（ghalint）**：`gha-lint` ジョブ（固定版を checksum 検証して実行）＋ pre-commit hook。permissions 最小化、`timeout-minutes` 必須、SHA 固定などのポリシーを強制（pinact と同じ作者で思想一致。pinact=pin / ghalint=lint）。
- **secret スキャン（gitleaks）**：ハードコードされた secret を commit 前、push 前、マージ前に検出する。
  - commit 前は、pre-commit hook が staged 差分を `gitleaks git --staged` で検査する。
  - push 前は、pre-push hook（`gitleaks-push`）が push するコミットの範囲を `gitleaks git --log-opts` で検査する。
    - `--no-verify` や rebase などで commit 時の検査を通らなかったコミットが GitHub に渡るのを防ぐ。
  - マージ前は、`gitleaks` ジョブ（固定版を checksum 検証）が `gitleaks dir .` で作業ツリー全体を検査する。
    - 履歴は見ないため、後のコミットで消した secret は検出できない。

### 外部依存の SHA と checksum 固定（4 経路）

- **外部依存の SHA と checksum の固定を CI で強制**（4 経路すべて）：

  | 経路 | pin する | 強制（CI ジョブ） |
  |---|---|---|
  | GitHub Actions (`uses:`) | pinact / Renovate(`pinGitHubActionDigests`) | `pin-actions`（pinact-action `fix:false`） |
  | pre-commit hook (`rev`) | 手動 / Renovate | `pin-hooks`（`rev` が 40 桁 SHA で、行末に `# frozen: <tag>` があり、そのタグの指すコミットと一致するか検証。一致の照合は `git ls-remote` を使うので CI だけで行い、prek hook は形だけ見る） |
  | mise 管理 CLI ツール | `mise lock --platform linux-x64,macos-arm64` → `mise.lock` | `mise-lock`（`MISE_SAFE=1` で `mise.lock` を消して作り直し、`git diff --exit-code` でコミット済みの内容と比べる。`mise lock --check` は version の整合性しか確認せず、URL / checksum の改ざんを検出できないため）／security-audit の各 job は信頼済み base の mise 設定でツールを入れる |
  | Docker ベースイメージ (`FROM`) | Renovate(`docker:pinDigests`) | `docker`（全 `FROM` が `@sha256:` か検証 + hadolint(recursive) + compose 構文） |

  検査ロジックは `scripts/check-*.sh` に集約し、CI と prek hook が同じ実装を共有する（挙動差や修正漏れの防止。`check-vocab-sync.sh` だけは prek 専用）。
- **固定できていない範囲（hadolint-action のベースイメージ）**：`hadolint/hadolint-action` は Docker コンテナの action で、action 側の Dockerfile がベースイメージをタグで参照している（v3.3.0 では `FROM ghcr.io/hadolint/hadolint:v2.14.0-debian`）。`uses:` を SHA で固定しても、このタグが付け替えられると CI で動く hadolint が変わる。`docker` ジョブの digest 検証はこのリポジトリの Dockerfile だけを対象にしており、action 側の Dockerfile は検証しない。GitHub Actions の workflow lockfile もコンテナイメージを対象にしないので、lockfile に移行してもこの範囲は残る。塞ぐなら hadolint-action をやめ、`hadolint/hadolint` のイメージを digest 付きで直接実行する。
- **`mise install` は CI でも実行する**：手動 `curl` + `sha256sum -c` の置換として `jdx/mise-action` で mise 自身を入れた上で `mise install --locked <tool>` する。`mise.toml` の `locked = true` により、`mise.lock` に URL とチェックサムの無いツールについてはインストールを失敗させる（fail-closed）。
- **trusted mise config（ハードニング）**：security-audit の各ジョブは、信頼済みの mise 設定（`pull_request` では base branch、`push: main` では HEAD の `mise.toml` / `mise.lock`）を workspace の外（`$RUNNER_TEMP/mise-trusted`）に取り出し、`mise -C` でそこを起点にツールを入れる。入れたツールは `mise exec` を通さず直接実行する。`jdx/mise-action` は cwd で `mise ls` / `mise env` を実行するので、checkout より前に置き、`env` / `export_path` / `add_shims_to_path` を false にして結果を後続 step に書き出させない。action はそれでも `MISE_TRUSTED_CONFIG_PATHS`（既定は workspace）を後続 step に書き出すため、step の `env` で workspace 外のパスを指定して workspace が信頼されるのを防ぐ。後続 step で workspace を cwd にして mise を呼ぶと PR head の設定が読まれるので、呼ばないこと。ツールを入れる step には、来歴検証の GitHub API が未認証の rate limit で落ちないよう、読み取り専用の `MISE_GITHUB_TOKEN`（`github.token`）を渡す。これで PR head の `mise.toml` / `mise.lock` に加え、`.mise.toml` や `.config/mise.toml` のような別名の設定ファイルもどの mise コマンドにも読まれないため、PR 側でツールを攻撃者バイナリに差し替えられたり、mise の設定経由でコードを実行されたりする経路を断つ。`push: main` では信頼済み main の設定を使うので、ツール bump の post-merge 実機検証として機能する。
- **mise-lock ジョブは PR head の設定を `MISE_SAFE=1` で検証する**：`MISE_SAFE=1` はジョブ全体に付け、`jdx/mise-action` の step も含むすべての mise コマンドに効かせる。safe mode の mise は、project 設定の `exec()` テンプレート、hooks、tasks、`_.source` を拒否し、`[env]` と `[settings]` を無視する。lock の作り直しはチェックサムの解決と来歴検証のために配布ファイルをダウンロードするだけでツールを実行しないので、PR head の設定をそのまま検証してよい。
- **trust model（正直版・必ず読む）**：`pull_request` の CI は **PR head の workflow / local action 定義で走る**。trusted config / guard step を含む `security-audit.yml` 自体も PR が改変できるため、**PR run は advisory** と位置付ける。advisory でも価値は残る（secret 不付与、`GITHUB_TOKEN` は read-only、public source のみで blast radius を限定する）。merge は **CODEOWNERS（対象は下の `CODEOWNERS` の項を参照） + branch protection の "Require review from Code Owners"** が authoritative なゲート。`push: main` の run は信頼済み main で走るため、ツール bump の **authoritative な post-merge 検証**を担う。
- **trusted config の取り出しを local composite action に括り出さない理由**：この step は『PR head の mise 設定を信用しない』ためのもの。そのロジックを PR head から `uses:` で読まれる local action に置くと、PR 側でその action ファイルを書き換えるだけで取り出しを no-op 化できる（trust boundary が壊れる）。よって `security-audit.yml` の 4 ジョブに inline で重複させ、同期コメントで保守する。
- **mise 設定 / CI workflow / local action / 検査の実装と設定を変更するときは、`CODEOWNERS` で maintainer のレビューを必須にする**：`mise.toml` / `mise.lock` / `.github/workflows/` / `.github/actions/` / `scripts/check-*.sh` / `scripts/test-check-*.sh` / `.pre-commit-config.yaml` / `renovate.json5` / `release-please-config.json` を `.github/CODEOWNERS` の対象にする。default branch の branch protection で "Require review from Code Owners" を ON にしないと無効になる点に注意（hard 条件）。
- **mise 自身のバージョン更新**：CI で使う mise のバージョンは、`security-audit.yml` の 4 ジョブと `pr-validation.yml` の `mise-lock` ジョブにある `jdx/mise-action` の `version:` に書く。この入力は Renovate の github-actions manager が `jdx/mise` として追従し、5 箇所をまとめて上げる。mise のバージョンが変わると `mise.lock` の形式（`lockfile_version`）も変わりうるので、その PR で `mise-lock` ジョブが fail したら、新しいバージョンの mise で `mise.lock` を作り直してコミットする。

### 手動での補強（推奨）

- **（推奨・補強・要手動）GitHub 純正 [Enforce SHA pinning](https://github.blog/changelog/2025-08-15-github-actions-policy-now-supports-blocking-and-sha-pinning-actions/)**：org/repo の allowed actions ポリシーで有効化すると、未 pin の action を含む workflow を **実行時にブロック**（迂回不可）。リポ外設定なので**手動で有効化する**:
  - Repo: Settings → Actions → General → Allowed actions の下の「Require actions to be pinned to a full-length commit SHA」を ON
  - Org: Organization Settings → Actions → Policies で同様に ON（配下リポへ一括適用）
  - 「弾く」だけで pin はしない（tag→SHA 変換は pinact/Renovate）。reusable workflow は tag 参照のまま許容される点に注意。
- **（推奨・要手動・ワンショット）[StepSecurity secure-repo](https://app.stepsecurity.io/securerepo) で一度監査**：push 後に対象リポを通すと、未ハードニング箇所（未 pin action や過剰権限など）を検出し修正 PR を提案。本テンプレは既に大半を満たすため、主に取りこぼし確認用。

## 運用上の注意

- `docs:` や `chore:` だけのコミットでも release PR が作られる（理由は「type 語彙」の節を参照）。
  - release PR をマージするまでリリースはされないので、`feat:` や `fix:` がたまるまでオープンにしたままでよい。
  - 特定の type で release PR を作成させたくない場合は `changelog-sections` で `"hidden": true` に設定するが、その type は CHANGELOG にも載らなくなる。
- `release-please-config.json` の `release-type` はテンプレート利用先のプロジェクト種別に合わせて差し替える（`node` / `python` / `rust` 等）。テンプレート本体は `simple`（`version.txt` と CHANGELOG.md を管理）。
- `.release-please-manifest.json` は Release Please が release PR で自動更新する。手動編集は初期バージョン設定時のみ。
- **Actions に PR の作成を許可する（要手動）**：Release Please は `GITHUB_TOKEN` で release PR を作る。リポジトリ（org 配下なら org も）の Settings → Actions → General で "Allow GitHub Actions to create and approve pull requests" を ON にしないと、Release ワークフローが `GitHub Actions is not permitted to create or approve pull requests` で失敗する。この設定は PR の承認も許すが、必須レビューを CODEOWNERS にしていれば `GITHUB_TOKEN` の承認でマージ条件は満たせない。
- **release PR と branch protection の注意**：GITHUB_TOKEN で作成・更新された release PR では、`on: pull_request` ワークフローの run が承認待ち（`action_required`）の状態で作成され、自動では始まらない（GitHub の仕様）。
  - required status check を設定している場合、run を承認して check が通るまで release PR をマージできない。
  - 対策は次のどちらかである。
    - マージ前に、書き込み権限のある人が PR の "Approve workflows to run" で run を承認する（release PR が更新されるたびに新しい run の承認が必要になる）。
    - GitHub App か PAT のトークンで release PR を作成し、承認なしで CI を動かす。

## ファイル一覧

| ファイル | 役割 |
|---|---|
| `release-please-config.json` | Release Please の設定（release-type / changelog-sections）。テンプレートでは `simple`、利用先で `node` / `python` / `rust` 等に差し替える |
| `.release-please-manifest.json` | 現在バージョンの記録。Release Please が release PR で自動更新 |
| `.github/workflows/release.yml` | push:main で Release Please を実行し release PR を管理。release 作成後に publish job を起動 |
| `.github/workflows/pr-validation.yml` | PR の必須チェック（PR title / Actions・hook の pin 検証 / mise.lock 整合 / pnpm-mise-sync / Docker 検証）。mise で入れたツールを実行する 4 ジョブは `security-audit.yml` に分離 |
| `.github/workflows/security-audit.yml` | ツール実行の 4 ジョブ（gha-lint / gitleaks / trivy / pnpm-audit）。信頼済みの mise 設定でツールを入れてツール差し替えを防ぎ、`push: main` でも実行して bump の post-merge 検証を行う |
| `renovate.json5` | 依存更新（cooldown + digest 固定） |
| `.pre-commit-config.yaml` | prek フック（conventional-pre-commit の commit message 検証と、pinact などの local hook。remote hook の `rev` は SHA 固定） |
| `mise.toml` / `mise.lock` | CI/ローカル共通の CLI ツール（prek / pinact / ghalint / gitleaks / trivy / pnpm / hadolint）の version・checksum 固定の唯一の SoT。hadolint はローカル hook だけが使い、CI は `hadolint/hadolint-action` で実行する |
| `.github/CODEOWNERS` | mise 設定、CI workflow、local action、検査スクリプト、`.pre-commit-config.yaml`、`renovate.json5`、`release-please-config.json` を maintainer のレビュー対象に（branch protection の "Require review from Code Owners" と併用。CI/provisioning と guard を変える PR は maintainer の承認を通す） |
| `scripts/check-*.sh` | CI と prek が共有する検査（hook rev / Docker digest / pnpm-mise sync）と、prek だけが使う検査（vocab sync） |
| `examples/docker-node/` | サンプル（Node + pnpm + TypeScript。`pnpm-lock.yaml`・`packageManager` 固定（Docker では `COREPACK_VERSION` で固定した corepack を npm からインストールして有効化）、`pnpm-workspace.yaml` で supply-chain 設定、multi-stage(tsc build) + digest 固定 Dockerfile + compose）。`docker` / `pnpm audit` ジョブの検証対象。README あり |

## 参考

[Release Please](https://github.com/googleapis/release-please) ／ [release-please-action](https://github.com/googleapis/release-please-action) ／ [conventional-pre-commit](https://github.com/compilerla/conventional-pre-commit) ／ [action-semantic-pull-request](https://github.com/amannn/action-semantic-pull-request) ／ [pinact](https://github.com/suzuki-shunsuke/pinact) ／ [Renovate](https://docs.renovatebot.com/)（[cooldown](https://docs.renovatebot.com/key-concepts/minimum-release-age/)）／ [mise](https://mise.jdx.dev/) ／ [prek](https://github.com/j178/prek) ／ [Conventional Commits](https://www.conventionalcommits.org/)
