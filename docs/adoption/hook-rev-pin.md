# hook-rev-pin（pre-commit hook rev の SHA 固定）

- 参照: `scripts/check-hook-rev-sha.sh`、`pin-hooks`ジョブ、`.pre-commit-config.yaml`
- 抜き出すもの: `pr-validation.yml` の `pin-hooks` ジョブ + `scripts/check-hook-rev-sha.sh`。
- AskUser: なし（採用 or 不採用のみ。`renovate` があれば更新は自動）
- 生成: `.pre-commit-config.yaml` の各 `rev:` を full SHA に固定する。`mise exec -- prek auto-update --freeze` でタグ→SHA に凍結できる（pre-commit を使う場合は `pre-commit autoupdate --freeze`。サブコマンド名が prek=`auto-update` / pre-commit=`autoupdate` で異なる点に注意）。凍結後の行は `rev: <SHA>  # frozen: <tag>` になる。
- 注意: 行末コメントは `# frozen: <tag>` の形を保つ。`# <tag>` に書き換えると、Renovate の pre-commit manager が SHA をバージョンとして解釈できず、hook が更新されなくなる。`scripts/check-hook-rev-sha.sh` はこのコメントが無い `rev` も失敗にする。
- 検証: `bash scripts/check-hook-rev-sha.sh`
- GitHub 手動設定: `pin-hooks` ジョブを `main` の Branch protection で required check 化（任意・運用次第）
- 依存: `foundation`（`.pre-commit-config.yaml` が前提）
