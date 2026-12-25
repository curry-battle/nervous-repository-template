# Changelog

## [0.2.0](https://github.com/curry-battle/nervous-repository-template/compare/v0.1.0...v0.2.0) (2026-12-25)


### ⚠ BREAKING CHANGES

* drop the Rust example and keep only the Node example ([#54](https://github.com/curry-battle/nervous-repository-template/issues/54))

### Features

* **examples:** split into docker-node/docker-rust and add per-language supply-chain checks ([#6](https://github.com/curry-battle/nervous-repository-template/issues/6)) ([55c89c3](https://github.com/curry-battle/nervous-repository-template/commit/55c89c3e22cb8cbd2203e68ce2b72f90af46387a))
* migrate release automation from Release Drafter to Release Please ([#17](https://github.com/curry-battle/nervous-repository-template/issues/17)) ([1cb993e](https://github.com/curry-battle/nervous-repository-template/commit/1cb993e178bef819d61dde7315ee4d34b1420286))
* scaffold conventional-rules + supply-chain release template ([5028c1b](https://github.com/curry-battle/nervous-repository-template/commit/5028c1b1d6c5d2d634989a8bad41a633726210da))


### Bug Fixes

* **deps:** pin dependencies ([#32](https://github.com/curry-battle/nervous-repository-template/issues/32)) ([8d8702d](https://github.com/curry-battle/nervous-repository-template/commit/8d8702d725c470a407576fd71717377c6b830269))
* **renovate:** cover examples and group pnpm updates ([#28](https://github.com/curry-battle/nervous-repository-template/issues/28)) ([f872c67](https://github.com/curry-battle/nervous-repository-template/commit/f872c67be23bd4fd5c0a730bb5cdb2f3e40b80bb))
* **renovate:** stop pinning digests for jdx/mise from mise-action ([#45](https://github.com/curry-battle/nervous-repository-template/issues/45)) ([4eebff2](https://github.com/curry-battle/nervous-repository-template/commit/4eebff21605486c35345f4e42b53c8b06e1efd1a))
* **renovate:** use frozen comments so pre-commit hooks are detected ([#41](https://github.com/curry-battle/nervous-repository-template/issues/41)) ([09c93cf](https://github.com/curry-battle/nervous-repository-template/commit/09c93cfd3af7362e4b038550bd2d251c6aa5c584))
* run the local hadolint hook through mise ([#67](https://github.com/curry-battle/nervous-repository-template/issues/67)) ([14454c6](https://github.com/curry-battle/nervous-repository-template/commit/14454c6743c321e8970dcc54ebdfaa62bb635bda))


### Refactoring

* drop the Rust example and keep only the Node example ([#54](https://github.com/curry-battle/nervous-repository-template/issues/54)) ([b6a7c23](https://github.com/curry-battle/nervous-repository-template/commit/b6a7c231d61c4b1160770b7d63840ff32d2991c5))
* **renovate:** rely on aqua-renovate-config preset for registries[].ref ([#12](https://github.com/curry-battle/nervous-repository-template/issues/12)) ([17ebcea](https://github.com/curry-battle/nervous-repository-template/commit/17ebcea95f02aa5122a5f512282d2ffb40d006ea))


### Maintenance

* align adoption docs with the implementation ([#56](https://github.com/curry-battle/nervous-repository-template/issues/56)) ([a33919d](https://github.com/curry-battle/nervous-repository-template/commit/a33919d2caa71d3e6ae410295590d32687d61c0e))
* **aqua:** migrate CLI tool provisioning from mise to aqua ([#7](https://github.com/curry-battle/nervous-repository-template/issues/7)) ([9b34a17](https://github.com/curry-battle/nervous-repository-template/commit/9b34a176ce9cc3e9b872faaa72f1ac7a7c427c1e))
* correct type-vocab single source reference to design.md ([9f32ab3](https://github.com/curry-battle/nervous-repository-template/commit/9f32ab33c91ca1e4d50a5137b4c8b2655e3a2d93))
* **deps:** pin node.js ([#31](https://github.com/curry-battle/nervous-repository-template/issues/31)) ([17df87b](https://github.com/curry-battle/nervous-repository-template/commit/17df87bab5f02f8a6958c154de6ea4b7cd1c8206))
* **deps:** update actions/checkout action to v6 ([#2](https://github.com/curry-battle/nervous-repository-template/issues/2)) ([076c74d](https://github.com/curry-battle/nervous-repository-template/commit/076c74de905ca869e5331b76edddc644a098d38f))
* **deps:** update amannn/action-semantic-pull-request action to v6.1.4 ([#23](https://github.com/curry-battle/nervous-repository-template/issues/23)) ([b1aa7ba](https://github.com/curry-battle/nervous-repository-template/commit/b1aa7ba94becdb340a1e9138ab70bebf658ad463))
* **deps:** update dependencies from open Renovate PRs ([#62](https://github.com/curry-battle/nervous-repository-template/issues/62)) ([e584b3a](https://github.com/curry-battle/nervous-repository-template/commit/e584b3a0ec797fcc74d2ab9af2647220e1b95dfb))
* **deps:** update dependencies from open Renovate PRs ([#68](https://github.com/curry-battle/nervous-repository-template/issues/68)) ([d047e67](https://github.com/curry-battle/nervous-repository-template/commit/d047e6778801cae61cb0087385d39764eda802f7))
* **deps:** update dependency aqua:suzuki-shunsuke/pinact to v4.1.1 ([#24](https://github.com/curry-battle/nervous-repository-template/issues/24)) ([fdc540c](https://github.com/curry-battle/nervous-repository-template/commit/fdc540c0f8e3052dbb6cd404b2cb6cf060a1cec4))
* **deps:** update node:22-alpine digest to Node.js 22.23.4 ([#19](https://github.com/curry-battle/nervous-repository-template/issues/19)) ([f5d5ec1](https://github.com/curry-battle/nervous-repository-template/commit/f5d5ec152920ececa890e193fef169f5f7767ba9))
* **deps:** update pnpm to v11.11.0 [security] ([#29](https://github.com/curry-battle/nervous-repository-template/issues/29)) ([fbcb058](https://github.com/curry-battle/nervous-repository-template/commit/fbcb05878c0e19540741c5582811896847182fdb))
* **deps:** update release-drafter/release-drafter action to v7 ([#3](https://github.com/curry-battle/nervous-repository-template/issues/3)) ([afe9e30](https://github.com/curry-battle/nervous-repository-template/commit/afe9e30ed8324ce83e74dbd61cc98f563f24d009))
* document the Actions setting that lets Release Please open PRs ([#61](https://github.com/curry-battle/nervous-repository-template/issues/61)) ([d59198c](https://github.com/curry-battle/nervous-repository-template/commit/d59198cf996f75e746f1bc590dd5ab765beb7379))
* drop branch name checks and switch commit message checks to conventional-pre-commit ([#69](https://github.com/curry-battle/nervous-repository-template/issues/69)) ([44a107f](https://github.com/curry-battle/nervous-repository-template/commit/44a107fd38fb70183f40ded58700dd845a0cd52b))
* drop branch-name Conventional Branch check from CI ([5dabb0e](https://github.com/curry-battle/nervous-repository-template/commit/5dabb0e5a0a29c990e8b3e9b27c4fe7a5b1bdb4c))
* mark Branch protection and CODEOWNERS as recommended in README quick start ([a98672f](https://github.com/curry-battle/nervous-repository-template/commit/a98672f965ea25bddfc8a39527d1c5adde7f9ab3))
* normalize em-dash to colon and parallel separators in prose ([bfecd31](https://github.com/curry-battle/nervous-repository-template/commit/bfecd312ecb23d368a68467ca8e3d002a996c845))
* note OSS alternatives for self-rolled check scripts ([3170a31](https://github.com/curry-battle/nervous-repository-template/commit/3170a315ddb816052ddc7c4a50f2aac920950206))
* note that PR and issue templates are samples ([af24f2c](https://github.com/curry-battle/nervous-repository-template/commit/af24f2c0d64a35876b70f9612acb79aad0054983))
* note that the hadolint-action base image is not pinned ([#40](https://github.com/curry-battle/nervous-repository-template/issues/40)) ([e965445](https://github.com/curry-battle/nervous-repository-template/commit/e9654452f077f6bcbd6d819cfa9de5d0ac839a60))
* pnpm を 11.29.1 に上げる ([#75](https://github.com/curry-battle/nervous-repository-template/issues/75)) ([1eebb0d](https://github.com/curry-battle/nervous-repository-template/commit/1eebb0d34c076a405a9d523611abdd10bb515064))
* refine docs and fix stale config comments ([d146653](https://github.com/curry-battle/nervous-repository-template/commit/d14665395d156611358d85ecf7559104b306a0bc))
* **release-drafter:** disable releaser on pull_request events ([3baff0e](https://github.com/curry-battle/nervous-repository-template/commit/3baff0e5c727b37e75f59e6a4264abc022df2fdf))
* **renovate:** migrate config by hand and disable configMigration ([#38](https://github.com/curry-battle/nervous-repository-template/issues/38)) ([0dc22a9](https://github.com/curry-battle/nervous-repository-template/commit/0dc22a9689bb34cbb33dff0490b490acfbb7cefd))
* **renovate:** set mode to full to override Mend silent default ([77ca447](https://github.com/curry-battle/nervous-repository-template/commit/77ca44746e9c3f9421fb58e83520e38b5dcb9c54))
* replace aqua with mise for CLI tool provisioning ([#21](https://github.com/curry-battle/nervous-repository-template/issues/21)) ([50bb4a0](https://github.com/curry-battle/nervous-repository-template/commit/50bb4a00eb8c4601295d6a966eb723acdd58d1b7))
* split adoption-guide into per-module files and add Claude Code rules ([#9](https://github.com/curry-battle/nervous-repository-template/issues/9)) ([cc6b8fb](https://github.com/curry-battle/nervous-repository-template/commit/cc6b8fbc091882d2293cc5b6ac6a015fbbcae990))
* state that Renovate regenerates mise.lock ([#48](https://github.com/curry-battle/nervous-repository-template/issues/48)) ([c0869ad](https://github.com/curry-battle/nervous-repository-template/commit/c0869ad82896e9b433fc91350e083fe19581916b))
* update Node to 26 and group Node major updates ([#34](https://github.com/curry-battle/nervous-repository-template/issues/34)) ([78b69dd](https://github.com/curry-battle/nervous-repository-template/commit/78b69dde14fdcdaef7eb478387d6984a013c7120))
* verify hook revs point to the tagged commit, not the tag object ([#53](https://github.com/curry-battle/nervous-repository-template/issues/53)) ([dbd4ae0](https://github.com/curry-battle/nervous-repository-template/commit/dbd4ae02298fc875d60043fc23bc6004be0b0938))
