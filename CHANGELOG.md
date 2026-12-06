# Changelog

## [1.3.1](https://github.com/tris203/precognition.nvim/compare/v1.3.0...v1.3.1) (2026-12-06)


### Bug Fixes

* align virtual lines with inline virtual text indentation ([#135](https://github.com/tris203/precognition.nvim/issues/135)) ([dd1f049](https://github.com/tris203/precognition.nvim/commit/dd1f0492223b8052b5ddf0a62b01da9a016bc5f0))
* **ci:** nightly tab test and typecheck LuaLS install ([#146](https://github.com/tris203/precognition.nvim/issues/146)) ([e8f7f90](https://github.com/tris203/precognition.nvim/commit/e8f7f9096aa38842af8a8c5513fa4ee54a771833))
* handle NUL bytes in the current line ([#145](https://github.com/tris203/precognition.nvim/issues/145)) ([1b9d115](https://github.com/tris203/precognition.nvim/commit/1b9d115f493ead89612669f4c51e74992205c2e3))
* prevent targeted hints from polluting macro recordings ([#133](https://github.com/tris203/precognition.nvim/issues/133)) ([ea4f369](https://github.com/tris203/precognition.nvim/commit/ea4f3691d3e5b8c0e3b31ce1ac4bcc66a27d6a52))
* **sim:** replace unloaded simulation buffer ([#130](https://github.com/tris203/precognition.nvim/issues/130)) ([201da44](https://github.com/tris203/precognition.nvim/commit/201da44c95c634ae9d99414ec3cf8fc582fb323b))


### Performance Improvements

* run the DTS about 8x faster and trim sim motion work ([#143](https://github.com/tris203/precognition.nvim/issues/143)) ([af99323](https://github.com/tris203/precognition.nvim/commit/af99323ea0942aac39b65dca2bac7bb1174c010f))

## [1.3.0](https://github.com/tris203/precognition.nvim/compare/v1.2.0...v1.3.0) (2026-05-12)


### Features

* add full-width virtual line highlighting ([#116](https://github.com/tris203/precognition.nvim/issues/116)) ([a3f5e28](https://github.com/tris203/precognition.nvim/commit/a3f5e28709575be644687d57ea7116542975798d))
* add optional debounce ([#55](https://github.com/tris203/precognition.nvim/issues/55)) ([caad869](https://github.com/tris203/precognition.nvim/commit/caad869f276f569a2283a83e3eddf452cbdef61c))
* add text object range previews ([#118](https://github.com/tris203/precognition.nvim/issues/118)) ([dea5419](https://github.com/tris203/precognition.nvim/commit/dea5419d6b277f8c57ccc125c95cc39630512e0c))
* motions with count ([#17](https://github.com/tris203/precognition.nvim/issues/17)) ([1e90942](https://github.com/tris203/precognition.nvim/commit/1e90942a73fea4ef3e31579ec19b127a31bf4b21))
* **precognition:** add line wrapping for virtual lines ([#74](https://github.com/tris203/precognition.nvim/issues/74)) ([8ccf518](https://github.com/tris203/precognition.nvim/commit/8ccf518bb70fe44cfd0ecd1451189925cb597b15))
* **simulation:** add simulation motions adapter ([#98](https://github.com/tris203/precognition.nvim/issues/98)) ([06e4bfa](https://github.com/tris203/precognition.nvim/commit/06e4bfa339ddc55a49fd1adcbb403f6e0855c43b))
* **targeted_motions:** add targeted motion discovery hints ([#124](https://github.com/tris203/precognition.nvim/issues/124)) ([25f6a87](https://github.com/tris203/precognition.nvim/commit/25f6a87524c04d6587b43ecae5a0d300b60e77d8))


### Bug Fixes

* preserve visual text object hints ([#119](https://github.com/tris203/precognition.nvim/issues/119)) ([43e332a](https://github.com/tris203/precognition.nvim/commit/43e332afa7fef737d61ec821c51eab943d72a796))

## [1.2.0](https://github.com/tris203/precognition.nvim/compare/v1.1.0...v1.2.0) (2025-08-14)


### Features

* add function to get visible state ([#92](https://github.com/tris203/precognition.nvim/issues/92)) ([0189e8d](https://github.com/tris203/precognition.nvim/commit/0189e8d6f96275a079b2805d68d49414871885cd))
* allow integrations for custom motions ([#103](https://github.com/tris203/precognition.nvim/issues/103)) ([80ac0a9](https://github.com/tris203/precognition.nvim/commit/80ac0a99064eba71894dd164e891cc5d7e05827e))
* **tests:** dts testing ([32d653e](https://github.com/tris203/precognition.nvim/commit/32d653e08ce1f64da33397e1b5245d570fbfaef8))
* **utils:** enhance inlay hint spacing calculation ([#95](https://github.com/tris203/precognition.nvim/issues/95)) ([531971e](https://github.com/tris203/precognition.nvim/commit/531971e6d883e99b1572bf47294e22988d8fbec0))


### Bug Fixes

* **horizontal_motions:** edge cases around end words ([24f2cc5](https://github.com/tris203/precognition.nvim/commit/24f2cc51dccecec4cf3de04bfbd14f5b9e79df0b))
* **horizontal_motions:** fix matching pairs edge cases ([35a76ac](https://github.com/tris203/precognition.nvim/commit/35a76ac5b8b020704cb399980e4bcc910f676e93))
* preserve PrecognitionHighlight through colorscheme changes ([#90](https://github.com/tris203/precognition.nvim/issues/90)) ([19d9706](https://github.com/tris203/precognition.nvim/commit/19d970623b752448abe023bb6684a76141ca200a))
* **ui:** align virtual text correctly when using tab indentation ([#108](https://github.com/tris203/precognition.nvim/issues/108)) ([a0ed9c9](https://github.com/tris203/precognition.nvim/commit/a0ed9c97b24002394201c39755e10495d47b2d3f))

## [1.1.0](https://github.com/tris203/precognition.nvim/compare/v1.0.0...v1.1.0) (2024-10-12)


### Features

* disable by filetype ([#78](https://github.com/tris203/precognition.nvim/issues/78)) ([2a566f0](https://github.com/tris203/precognition.nvim/commit/2a566f03eb06859298eff837f3a6686dfa5304a5))
* inlay hints ([#38](https://github.com/tris203/precognition.nvim/issues/38)) ([6772d3a](https://github.com/tris203/precognition.nvim/commit/6772d3a6aa98f6e68b53fd7d4dfd7762bf3ae3bf))
* toggling returns visible value ([#73](https://github.com/tris203/precognition.nvim/issues/73)) ([6aab38a](https://github.com/tris203/precognition.nvim/commit/6aab38a34847bc2881138541ed5a91ed7b058086))


### Bug Fixes

* **horizontal_motions:** handle quoted strings in word boundaries ([#68](https://github.com/tris203/precognition.nvim/issues/68)) ([7a76d43](https://github.com/tris203/precognition.nvim/commit/7a76d432f9d30f7ae79968a464d2fced69149d39))
* support calling setup() w/o args ([#71](https://github.com/tris203/precognition.nvim/issues/71)) ([02dcc8f](https://github.com/tris203/precognition.nvim/commit/02dcc8f8db677fe02d2dd68da6155177283fe711))
* **utils:** blacklisted buffers ([#84](https://github.com/tris203/precognition.nvim/issues/84)) ([de72c68](https://github.com/tris203/precognition.nvim/commit/de72c68e9a5fb76b030a40122b02c2ec4c7fb029))
* **utils:** handle inlay hint label correctly ([#82](https://github.com/tris203/precognition.nvim/issues/82)) ([8a81c31](https://github.com/tris203/precognition.nvim/commit/8a81c310b4e76b4884fc5350a5741cf683c645c7))

## 1.0.0 (2024-06-09)


### ⚠ BREAKING CHANGES

* API Config changes/Types ([#9](https://github.com/tris203/precognition.nvim/issues/9))

### Features

* { and } gutter hints ([f13e0f2](https://github.com/tris203/precognition.nvim/commit/f13e0f2d2de7c679978dc367e9ef6e67ed2b2b8f))
* % support ([#8](https://github.com/tris203/precognition.nvim/issues/8)) ([fd62c75](https://github.com/tris203/precognition.nvim/commit/fd62c753bd0a8e57772ad7e9a0346431a51ee52e))
* add `Precognition` command ([#58](https://github.com/tris203/precognition.nvim/issues/58)) ([c7b4be4](https://github.com/tris203/precognition.nvim/commit/c7b4be4e4eb219d534910fbb20571b96d3d87d37))
* add peek function ([7851c33](https://github.com/tris203/precognition.nvim/commit/7851c33dc410546f8765964e4164231323e36c07))
* API Config changes/Types ([#9](https://github.com/tris203/precognition.nvim/issues/9)) ([563b5d2](https://github.com/tris203/precognition.nvim/commit/563b5d29cc23dee5b1f90ed726356c1fb049f85c))
* b motion, skipcol for overlapping motions in render ([7eb18cf](https://github.com/tris203/precognition.nvim/commit/7eb18cf8a450db6e4389d80f8526f364bdf08469))
* basic hinting behavior with ^ and $ motions ([2672029](https://github.com/tris203/precognition.nvim/commit/2672029a3c87b21b051c89990f51710cf0254f29))
* big word support ([#23](https://github.com/tris203/precognition.nvim/issues/23)) ([672a00f](https://github.com/tris203/precognition.nvim/commit/672a00f839078d80feff38ad5f13d949dabd32bf))
* blacklist buffers ([#12](https://github.com/tris203/precognition.nvim/issues/12)) ([75db367](https://github.com/tris203/precognition.nvim/commit/75db367ccc30ddc3abeea07da644d0e0181b940c))
* custom highlight colors ([#28](https://github.com/tris203/precognition.nvim/issues/28)) ([455f527](https://github.com/tris203/precognition.nvim/commit/455f5275649990f99449ac152a832dc7a9b42a6a))
* e-motion and prepare for tests ([8def51c](https://github.com/tris203/precognition.nvim/commit/8def51c1907a0d92966b040703d7c7fd1f5dc608))
* further customise highlight colors ([#31](https://github.com/tris203/precognition.nvim/issues/31)) ([83d452d](https://github.com/tris203/precognition.nvim/commit/83d452db377867729230a7fbf806c39fa2977a9b))
* Gutter hints for vertical movement ([00902be](https://github.com/tris203/precognition.nvim/commit/00902be32a902544548ccb845f9946eaa79198a7))
* hint prio ([5c6f374](https://github.com/tris203/precognition.nvim/commit/5c6f3747d6cb0753eea12008f6861bac0189ed6b))
* initial API and main module structure ([9a2f371](https://github.com/tris203/precognition.nvim/commit/9a2f371ec056fdc042dcdd9004734b3098eeaad8))
* remove CursorHold dependency ([#16](https://github.com/tris203/precognition.nvim/issues/16)) ([ba2147d](https://github.com/tris203/precognition.nvim/commit/ba2147d7425153a75568c2e529d82f192b0a5d91))
* startVisible flag ([c292777](https://github.com/tris203/precognition.nvim/commit/c292777ed6e701e5d376b2f545bdb445d3635c30))
* support "prio" priority value for gutter marks ([#43](https://github.com/tris203/precognition.nvim/issues/43)) ([cab9d0a](https://github.com/tris203/precognition.nvim/commit/cab9d0a50be7c3c3d097cf96e50785ce9c5bb2f0))
* use nvim's `utf_class` via ffi for char classing ([#49](https://github.com/tris203/precognition.nvim/issues/49)) ([488dc26](https://github.com/tris203/precognition.nvim/commit/488dc265d3bd4f68834540ca5b3a13af5925bae6))
* w motion, show/hide/toggle functions ([a6709ff](https://github.com/tris203/precognition.nvim/commit/a6709ff478ff021ca89f358400e2dd0ac9a024a0))
* **wip:** w motion ([f0bcfb0](https://github.com/tris203/precognition.nvim/commit/f0bcfb0ebe4551980bb534e5131bb54145b7253f))


### Bug Fixes

* a lot of edge cases ([#4](https://github.com/tris203/precognition.nvim/issues/4)) ([ee3f8a6](https://github.com/tris203/precognition.nvim/commit/ee3f8a66d6f38b4832804c03b44836e04b4e6761))
* e motion - behind cursor ([a9a1b1d](https://github.com/tris203/precognition.nvim/commit/a9a1b1d1123fcb1c5c4381fa5d4c705d835940af))
* e motion ([#21](https://github.com/tris203/precognition.nvim/issues/21)) ([2feea7e](https://github.com/tris203/precognition.nvim/commit/2feea7e6b2e27afd9b5571dd60baccc75ea9b160))
* empty line fix ([105fb2b](https://github.com/tris203/precognition.nvim/commit/105fb2b26a5c20f43be50679a2c24a00cd28b869))
* hint precendce ([314d430](https://github.com/tris203/precognition.nvim/commit/314d430245ce3ebb16ab2922ba0f42a5c0206bc3))
* more buffnr flexibility ([99dd135](https://github.com/tris203/precognition.nvim/commit/99dd135eb7d50a58eb5b6ee17cdf1a3d386e9fc2))
* multibyte chars in text lines ([#48](https://github.com/tris203/precognition.nvim/issues/48)) ([f893367](https://github.com/tris203/precognition.nvim/commit/f893367e00f618b8b2eddd38db2ac2b5676390b7))
* next/prev paragraph when lines contain whitespace ([#30](https://github.com/tris203/precognition.nvim/issues/30)) ([7a4c5eb](https://github.com/tris203/precognition.nvim/commit/7a4c5eb483123d5bb3fd4b02c984dd153a2118d6))
* normal buffers only ([d31d493](https://github.com/tris203/precognition.nvim/commit/d31d4937a78cfef3dc76431a6b49d77bfb82ed95))
* offset for backwards matching pairs motion ([#51](https://github.com/tris203/precognition.nvim/issues/51)) ([22d7b41](https://github.com/tris203/precognition.nvim/commit/22d7b4113086c833063eaaa3d31621ab54c055b6))
* partial config type ([#10](https://github.com/tris203/precognition.nvim/issues/10)) ([b948966](https://github.com/tris203/precognition.nvim/commit/b948966f5ad5cf7818915de34ad6a31c5cfa2671))
* remove extra space when the cursor is mid-word ([6dd0c62](https://github.com/tris203/precognition.nvim/commit/6dd0c62eced0e99596c2868dbe7a3235307cc45f))
* replacement characters ([#40](https://github.com/tris203/precognition.nvim/issues/40)) ([b40c353](https://github.com/tris203/precognition.nvim/commit/b40c3539f95504bea2ac4ac4dc866a95edba6d4d))
* respect shiftwidth/tabstop ([41b2a7b](https://github.com/tris203/precognition.nvim/commit/41b2a7bff2644750891ca8ba8a404e635d8b7062))
* skipcol offset ([ca9a0ef](https://github.com/tris203/precognition.nvim/commit/ca9a0ef7a16a1028adc078eaf4363309710a91fb))
* spacing issues ([836fc28](https://github.com/tris203/precognition.nvim/commit/836fc28bacd9f28ebff668256fa93cc2fad23691))
* w motions after EOL ([c4ed7ff](https://github.com/tris203/precognition.nvim/commit/c4ed7ff77e4e530e4b0695118333bcf36f98b9e9))


### Performance Improvements

* inline `require` calls to minimize startup cost ([#59](https://github.com/tris203/precognition.nvim/issues/59)) ([d3f33a9](https://github.com/tris203/precognition.nvim/commit/d3f33a9fea40ac60ae36da9213eea61470e73dba))
* more consistent rendering, less flicker ([66f1fc6](https://github.com/tris203/precognition.nvim/commit/66f1fc60a430bf07a70ddcb813e57ad4ce86acf0))
