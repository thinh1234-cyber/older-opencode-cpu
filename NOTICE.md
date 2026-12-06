# Upstream notices

The new recipe and test code are licensed under the root MIT license. Patch context and modified upstream code retain upstream ownership and licensing.

- The original Core 2 build recipe and patches came from [JoeJoeflyn/opencode-core2](https://github.com/JoeJoeflyn/opencode-core2), including the contributor's Highway workaround. This repository adapts the recipe for a pre-Penryn Pentium and adds GitHub Actions and target verification.

- Bun: MIT, as stated in [its pinned license file](https://github.com/oven-sh/bun/blob/38afee6c84fcf48c0edb2466aa4b27d287a59c30/LICENSE.md). That file also lists JavaScriptCore and other linked-library licenses.
- OpenCode: MIT, Copyright (c) 2025 opencode; the full notice is retained in [licenses/opencode-MIT.txt](licenses/opencode-MIT.txt).
- JavaScriptCore/WebKit source is fetched from the pinned upstream revision during a build. Git tracks the build recipe. The workflow packages test binaries and license notices in a short-lived Actions artifact.

The recipe's MIT license does not relicense Bun's or OpenCode's dependencies. See Bun's pinned `LICENSE.md` and its linked license texts for bundled components, including JavaScriptCore. Applicable component licenses govern binary redistribution.
