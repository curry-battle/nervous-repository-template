# nervous-repository-template

神経質気味な人のためのリポジトリテンプレート

含まれるもの：
- Conventional Commits を軸に commit / PR / リリースを規約で統一
- 外部依存 (GitHub Actions / pre-commit hook / mise tools) の SHA と checksum の固定を CI で強制
- Renovateによるライブラリ更新

## 包含されるもの

### 開発フロー

#### Conventional 規約の強制

| 目的 | ツール | チェックするタイミング |
|---|---|---|
| commit message を Conventional で強制 | [conventional-pre-commit](https://github.com/compilerla/conventional-pre-commit) | commit-msg hook |
| PR title を Conventional で強制 | [action-semantic-pull-request](https://github.com/amannn/action-semantic-pull-request) | PR（CI） |

#### リリース自動化

| 目的 | ツール | チェックするタイミング |
|---|---|---|
| CHANGELOG / semver / GitHub Release を自動管理 | [Release Please](https://github.com/googleapis/release-please) | main への push（CI） |

Squash マージを前提にしているため、PR title はそのまま `main` のコミットメッセージになり、
Release Please がそれを解析して release PR・CHANGELOG・semver を自動管理する。
この「PR title → `main` コミット → リリース」を一本に通すため、
commit / PR title / リリース分類のすべてを
Conventional Commits の type（`feat` / `fix` …）で統一している。

### セキュリティ・環境

#### サプライチェーン・セキュリティ

| 目的 | ツール | チェックするタイミング |
|---|---|---|
| Actions を SHA 固定 | [pinact](https://github.com/suzuki-shunsuke/pinact) | pre-commit hook<br />PR（CI） |
| workflow のセキュリティ lint | [ghalint](https://github.com/suzuki-shunsuke/ghalint) | pre-commit hook<br />PR と main への push（CI） |
| 依存更新（Actions / hook / mise / Docker / npm） | [Renovate](https://docs.renovatebot.com/) | 定期（Renovate スケジュール） |
| npm 依存の脆弱性監査（install せず lockfile + advisory API） | [pnpm audit](https://pnpm.io/cli/audit) | PR と main への push（CI） |
| secret の検出 | [gitleaks](https://github.com/gitleaks/gitleaks) | pre-commit hook<br />pre-push hook<br />PR と main への push（CI） |
| ファイルシステムの脆弱性 / 誤設定スキャン | [trivy](https://github.com/aquasecurity/trivy) | pre-commit hook<br />PR と main への push（CI） |

#### Docker

| 目的 | ツール | チェックするタイミング |
|---|---|---|
| Dockerfile lint + base image の digest 固定 | [hadolint](https://github.com/hadolint/hadolint) + 自前チェック（`examples/docker-node/` がサンプル） | pre-commit hook<br />PR（CI） |

#### 開発環境

| 目的 | ツール | チェックするタイミング |
|---|---|---|
| CLI ツールのバージョン・checksum 固定 | [mise](https://mise.jdx.dev/)（prek / pinact / ghalint / gitleaks / trivy / pnpm / hadolint の 7 ツール） | mise install 時<br />PR（CI で mise.lock 検証） |

hadolint は CI とローカルで経路が分かれる：CI は `hadolint/hadolint-action` (SHA pin)、ローカルの pre-commit hook は mise で入れた hadolint を使う。

## クイックスタート

```bash
mise install   # mise.lock の checksum で各 CLI を取得
mise exec -- prek install --hook-type pre-commit --hook-type commit-msg --hook-type pre-push
# tool を追加/変更したら: mise.toml を編集して `mise lock --platform linux-x64,macos-arm64` で mise.lock を更新
```

1. Squash merge のみ有効化（+ "Default to PR title for squash commits"）
2. [Renovate App](https://github.com/apps/renovate) を有効化
3. Settings → Actions → General の "Allow GitHub Actions to create and approve pull requests" を ON（Release Please が `GITHUB_TOKEN` で release PR を作るため。OFF だと Release ワークフローが失敗する）

### 推奨設定（任意）

- `main` の Branch protection で次の status check を required にすると、CI で失敗した PR を merge できなくなる:
  - PR / workflow 検証
    - `Validate PR title`
    - `Verify actions are SHA-pinned`
    - `Verify hooks are SHA-pinned`
    - `Verify mise.lock is current`
    - `Verify pnpm packageManager == mise.toml`
    - `Verify Docker (lint / digest-pinned / compose)`
    - `Lint workflows (ghalint)`
  - サプライチェーン監査
    - `Scan for secrets (gitleaks)`
    - `Scan filesystem (trivy)`
    - `Audit npm deps (pnpm audit)`
- mise 設定、CI workflow、検査スクリプト、各種設定を変更するときに maintainer のレビューを必須にするため `CODEOWNERS` を有効化（"Require review from Code Owners" を ON。対象は `.github/CODEOWNERS` を参照）

## このリポジトリの要素を自分のリポジトリに取り入れる

このテンプレートは全部入りだが、一部だけ（例: リリース自動化、サプライチェーン対策）を既存リポジトリへ移植することもできる。

移植は **AI エージェント（Claude / Codex 等）に任せる**のが楽。[docs/adoption-guide.md](./docs/adoption-guide.md) が LLM 向けのプレイブックで、エージェントに次のように頼むと、必要なモジュールと設定値を AskUser で確認しながら移植してくれる。

> このリポジトリの docs/adoption-guide.md に従って、リリース自動化を私のリポジトリに取り入れて

手で移植する場合も、モジュール一覧（区分 / 依存 / 参照ファイル）と落とし穴チェックリストの索引として使える。

## ドキュメント

3 層構成。深いほど具体的になる。

- [docs/design.md](./docs/design.md)：**設計の背景**：思想、type 語彙、リリースの流れ、サプライチェーン対策、運用ルール
- [docs/adoption-guide.md](./docs/adoption-guide.md)：**LLM 向け移植プレイブック (index)**：モジュール選択 → 設定値 AskUser → 適用の 4 ステップ
- [docs/adoption/](./docs/adoption/)：**モジュール詳細**：14 モジュール各々の「参照 / 抜き出すもの / AskUser / 生成 / 注意 / 検証 / GitHub 手動設定 / 依存」
