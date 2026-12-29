# Working on the game

Where everything is, and how to run, test and build it. The iPhone app has more in
[android/godot/README.md](../android/godot/README.md).

## How it fits together

All versions share one client. The duel runs on the Project Ignis/EDOPro core compiled to WebAssembly (`ocgcore-wasm`). The campaign rules are Python, run in the browser by Pyodide. Android wraps the same web client in a small WebView app.

## Project layout

| Path                                            | What it holds                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| ----------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `game/`                                         | Campaign rules shared by both builds, sorted into folders (below). Every module ships; in the page they run under Pyodide from `/game/game/` (`tools/build_android.py`, `android/web/mobile.js`). Modules keep flat names (`import content`): `game/game_path.py` puts each folder on `sys.path` and knows where `data/` and `saves/` are. Tools and tests put `game/` on `sys.path` and call `game_path.install()`. New functions get type hints; `core/game_types.py` names the shared shapes, and `python -m mypy` checks them.                                                                                                                         |
| `android/web/`                                  | The web/Android client. `index.html` and the `mobile.js` entry sit at its root; the stylesheets are SCSS in `styles/` (`mobile.scss` lists its parts in order), compiled to `.css` by `tools/build_styles.mjs`; every other module is in a feature folder of `src/` (`engine/` with `duel.js`, `ai/` with `smart_policy.js`, `duel/`, `deck/`, `shop/`, `mods/`, `multiplayer/` and so on; `generated/` holds the modules the build writes). `public/` holds the data and assets, served at the app's root; `vendor/` and `pyodide/` hold the vendored engine and Pyodide. Release builds bundle the modules into a few files (`tools/bundle_client.mjs`). |
| `android/godot/`                                | ROGUE DUELING for the iPhone, drawn by Godot, with the web client's rules engine behind it (`android/web/src/duel-link/`, `tools/godot/`). See [android/godot/README.md](../android/godot/README.md).                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| `android/src/`, `android/res/`                  | The Android WebView shell and in-app updater.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| `assets/data/`                                  | Game data in JSON: packs, characters, relics (`tuning.json`), opponents. CPU deck lists are in `assets/data/decks/*.ydk`. See [assets/data/EDITING.md](../assets/data/EDITING.md). `assets/data/sources/` keeps reference material that the game doesn't read.                                                                                                                                                                                                                                                                                                                                                                                             |
| `assets/img/`, `assets/audio/`, `assets/fonts/` | Card images, portraits, packs, relic icons; music and sound; fonts. Everything here is packaged, so keep source/working files elsewhere. The build serves them under their old paths (`assets/cards/...`, `assets/sfx/...`, `data/...`: `tools/asset_paths.py`), which mods and saves use.                                                                                                                                                                                                                                                                                                                                                                 |
| `third_party/CardScripts/`                      | EDOPro's official card scripts ([ProjectIgnis/CardScripts](https://github.com/ProjectIgnis/CardScripts)), a git submodule pinned to one commit.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| `third_party/BabelCDB/`                         | EDOPro's official card databases ([ProjectIgnis/BabelCDB](https://github.com/ProjectIgnis/BabelCDB)), a shallow git submodule pinned to one commit.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| `card-scripts/`                                 | Every card script the game changes or adds, at the same path as upstream; [card-scripts/README.md](../card-scripts/README.md) says why each one is there.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| `runtime/`                                      | Strings and textures used by the duel engine, plus two generated folders: `runtime/script/`, the card scripts made from the CardScripts submodule and `card-scripts/`, and `runtime/expansions/`, the card databases made from the BabelCDB submodule and this game's own rows (`tools/card_databases.py`).                                                                                                                                                                                                                                                                                                                                                |
| `multiplayer/`                                  | Cloudflare Workers for tag-duel rooms, replays and global stats, plus an optional self-hosted signaling server. See [multiplayer/README.md](../multiplayer/README.md).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `tools/`                                        | Build, release and data scripts.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| `tests/python/`                                 | pytest tests for the campaign rules in `game/` (`pyproject.toml`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| `tests/js/`                                     | Vitest tests for the web client (`vitest.config.mjs`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| `tests/e2e/`                                    | Playwright browser tests: the client in Chromium on the Vite dev server (`playwright.config.mjs`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| `_legacy/`                                      | The old standalone test scripts, archived and not run. See [_legacy/README.md](../_legacy/README.md).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| `docs/`                                         | Feature notes, release notes and historical reviews. See [docs/README.md](README.md).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |

The campaign modules in `game/` are sorted into folders (`game_path.FOLDERS`):

- **`core/`**, saves, game content and the shared campaign rules, plus `mobile_backend.py`, the client's entry point into Python: `storage.py`, `content.py`, `campaign.py`, `campaign_catalog.py`, `deck_files.py`, `custom_cards.py`, `encounters.py`, `loss_reason.py`, `debug_codes.py`, `mobile_backend.py`
- **`run/`**, a run from start to finish: encounters, bosses, modes, Tag, Collector, the shop and duel rewards: `campaign_expansion.py`, `run_timeline.py`, `endless.py`, `easy_mode.py`, `sandbox.py`, `secret_challenge.py`, `boss_selection.py`, `boss_preview.py`, `tag_campaign.py`, `collector.py`, `fallen_collectors.py`, `stall_weights.py`, `payment.py`, `deck_slots.py`, `deck_view.py`, `feedback_update.py`, `shop_rewards.py`, `duel_rewards.py`, `reward_slots.py`
- **`cards/`**, card rarity, packs and their odds, and randomized cards: `card_rarity.py`, `golden_cards.py`, `pack_odds.py`, `pack_merges.py`, `random_cards.py`, `randomizer.py`
- **`relics/`**, relics, their effects, fusions and the weights that pick them: `approved_relics.py`, `approved_relic_effects.py`, `archetype_relics.py`, `artifact_effects.py`, `artifact_expansion.py`, `artifact_text.py`, `choice_relics.py`, `cursed_relics.py`, `draft_relics.py`, `variant_relics.py`, `relic_affinity.py`, `relic_fusions.py`, `passives.py`, `pure_chaos.py`, `relics_dec9.py`, `relics_dec9b.py`, `relics_dec10.py`, `relics_dec10_a.py`, `relics_dec10_b.py`, `relics_dec10_c.py`, `relics_dec13.py`
- **`progression/`**, achievements, challenge levels, character unlocks, sleeves and device sync: `achievement_model.py`, `challenge_levels.py`, `character_progression.py`, `character_variants.py`, `unlocks.py`, `sleeve_progress.py`, `progress_sync.py`
- **`modding/`**, what mods change in the campaign (mod_hooks and the other `mod_*` modules): `mod_deck_rules.py`, `mod_events.py`, `mod_feats.py`, `mod_hooks.py`, `mod_modes.py`, `mod_randomizer.py`, `mod_relic_blocks.py`, `mod_saves.py`, `mod_shop.py`, `mod_shop_items.py`, `mod_unlocks.py`, `mod_weights.py`

## Prerequisites

| Tool                                        | Version            | Used for                                                                                    |
| ------------------------------------------- | ------------------ | ------------------------------------------------------------------------------------------- |
| [Python](https://www.python.org/downloads/) | 3.12               | The build and sync scripts, and pytest. 3.12 matches the Pyodide the game runs in the page. |
| [Node.js](https://nodejs.org/en/download)   | 22.12+ or 24 (LTS) | Vite, Vitest and the build's CPU policy check. Vitest needs at least 22.12.                 |
| [Git](https://git-scm.com/downloads)        | any recent         | Cloning, and the card script and card database submodules.                                  |

Python and Node must be on the PATH (`python --version`, `node --version`). The project's own copies are used instead
when present: `python/python.exe` and `runtime/ai/node.exe`.

The Python and npm packages (Pillow, pytest, Ruff, Vite, Vitest, Playwright, Prettier) are installed by the one-time setup below.

**Only for building the Android APK:** a JDK and the Android SDK files, unpacked into `dependencies/android/` (not in
Git): the JDK as `jdk/jdk-*/`, the build tools as `sdk/android-15/` and the platform jar as `sdk/android-35/android.jar`.
The webapp and local development do not need them.

## Running locally

For day-to-day work, run the web client with Vite. From the project root:

```powershell
# Once
npm install                                     # Vite, Vitest, Playwright, Prettier
npx playwright install chromium                 # the browser for the Playwright tests
python -m pip install -r requirements-dev.txt   # pytest, Pillow and Ruff
git submodule update --init --depth 1           # on a fresh clone

# Each session
python -B tools/build_android.py --sync-only    # bundle game/ and data/ into the client
npm run dev                                     # open http://localhost:5173
```

When you need to do what:

- **Changed JS or CSS in `android/web/`:** reload the page.
- **Changed Python in `game/` or anything in `data/`:** run `--sync-only` again, then reload. The page runs the campaign
  rules from the bundle the sync builds (`android/web/public/campaign-files.json`), not from `game/` directly.
- **Testing:** `npm test` runs Vitest and pytest, which don't need the dev server; `npm run test:e2e` runs the browser tests. See [Tests](#tests).
- **Checking the bundled web build:** `npm run build:vite` builds the client with Vite into `temp/vite-build/`
  (`vite.build.config.mjs`), and `npm run preview:vite` serves that build at http://localhost:4173. Run `--sync-only`
  first. This is a trial of the Vite build; releases don't use it yet.
- **Formatting:** `npm run js:fix` (Prettier) and `npm run py:fix` (Ruff, settings in `pyproject.toml`).
- **A release build** (APK and webapp): `Build Android and Web.cmd`, only when shipping; see [Building](#building).

## Tests

```powershell
npm test                                        # both: Vitest (tests/js), then pytest (tests/python)
npm run test:watch                              # Vitest only, re-running on changes
npm run test:py                                 # pytest only (same as python -m pytest)
npm run test:e2e                                # Playwright: tests/e2e in headless Chromium
npm run test:e2e:headed                         # the same in a visible browser window
```

Every pytest test gets its own empty save folder (`tests/python/conftest.py`), and the run fails if anything in `saves/` changed. The build runs `tests/js/cpu-parity.test.mjs` and stops if it fails.

The Playwright tests need the synced client (`--sync-only`) and use the Vite dev server: one already running on port 5173 (`npm run dev`), or one they start. The first, `tests/e2e/boot.spec.mjs`, boots the game to the title screen and checks the version label against `VERSION`, with no failed requests or page errors. Failures leave a trace in `temp/playwright/results/` (`npx playwright show-trace <trace.zip>`).

Write tests for behaviour, not for the text of the source. The Cloudflare Worker tests are separate: `npm test` in `multiplayer/cloudflare/`.

## Building

Release builds need the [prerequisites](#prerequisites) and the one-time setup from [Running locally](#running-locally).
The build runs the submodule update by itself if you forgot it, and fetches the duel engine package (ocgcore-wasm from
npm, checked against its checksum) the first time. `git clone --recursive` also works instead of the submodule update,
but downloads their whole history (over 200 MB more).

- `Build Android and Web.cmd` builds the APK into `releases/` and the webapp into `releases/web-<VERSION>`. Releases
  still come from the Python build (`tools/build_android.py`, `tools/build_pwa.py`), not from Vite.
- `python -B tools/build_android.py --sync-only` refreshes the client's data and assets without packaging an APK.
- `python -B tools/card_scripts.py` regenerates only the card scripts (`runtime/script/` and `android/web/public/scripts.json`) after a change in `card-scripts/`, `python -B tools/card_databases.py` only the card databases (`runtime/expansions/`), `python tools/english_cards.py CACHE_FOLDER` the official English names and pictures of cards only printed in Japan, `python tools/original_artworks.py CACHE_FOLDER` the Japanese artworks of cards altered for other countries, and `python -B tools/ocgcore_package.py` only the duel engine (`android/web/vendor/`).

Publishing is a separate step. See [tools/BUILDING.md](../tools/BUILDING.md), [tools/pwa/README.md](../tools/pwa/README.md) and [docs/ANDROID-DELTA-UPDATES.md](ANDROID-DELTA-UPDATES.md).

## What is not in Git

Saves (`saves/`), signing keys, service credentials, toolchains (`python/`, `dependencies/`), build output (`releases/`, `temp/`, `android/build/`) and caches are ignored on purpose. They stay on disk, so Git is not a backup of them. Keep saves and the Android signing key (`android/signing/`) backed up separately: replacing the key stops in-place app updates.

Some generated client files (`android/web/public/assets/`, `content.json`, `campaign-files.json` and others listed in `.gitignore`) are recreated by the build. So are the card scripts (`runtime/script/`, `android/web/public/scripts.json`; see `tools/card_scripts.py`), the card databases (`runtime/expansions/`; see `tools/card_databases.py`) and the duel engine (`android/web/vendor/`; see `tools/ocgcore_package.py`, which pins the ocgcore-wasm release and lists this game's fixes to it). The Pyodide files under `android/web/` are tracked because builds rely on them.

The EDOPro source tree (`edopro-source/`) and `tools/core/` are separate repositories and are not part of this one. `local/` holds ignored personal experiments and source artwork.
