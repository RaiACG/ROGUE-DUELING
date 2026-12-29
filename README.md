# ROGUE DUELING

**Duel, draft, and build a legend.** ROGUE DUELING is a single-player Yu-Gi-Oh! game for the iPhone and the PC, with
a full roguelike campaign, free duels with more than 14,000 cards, and a duel field where every summon is an event.

## The game

- **A roguelike campaign.** Choose a duelist, open booster packs from every era, and grow a deck from fight to fight.
  Relics bend the rules of every run, bosses wait at the end of each act, and endless mode goes on from there.
- **My Duelist.** Make a duelist of your own: a name, a picture, up to ten cards to start with and the relic of your
  choice. Keep several builds, win trophies and wear the titles they give.
- **Free duels.** Pick any deck against any opponent, or build one from every card of the game and share it as a deck
  code.
- **The real rules.** Fusion, Ritual, Synchro, Xyz, Pendulum and Link, played by a complete rules engine.
- **A field worth duelling on.** High-definition cards, artwork that steps out of its frame, a scene for each kind of
  summon, and arenas above the clouds, over lava and in the ice.
- **Your own artwork.** Give a card your own picture, choose its finish, and change the title screen.

## Get it

- **iPhone:** download `ROGUE-DUELING.ipa` from the newest "ios" entry under [Releases](../../releases) and install it
  with SideStore or LiveContainer. It is laid out for iPhone Duo, inside and outside.
- **PC (64-bit Windows):** download `ROGUE-DUELING-PC.zip` from the newest "pc" entry, unzip it and start
  `ROGUE-DUELING.exe`. It fits every display, ultrawide ones too. Esc goes back, F11 switches to full screen.

Each keeps a save of its own. The first start needs the internet: card pictures are downloaded once and then stay on
the device.

## Behind the scenes

The table is drawn by Godot. The rules run on the Project Ignis engine, and the campaign is written in Python.

- [docs/DEVELOPING.md](docs/DEVELOPING.md): the folder map, and how to run, test and build everything
- [android/godot/README.md](android/godot/README.md): the app for iPhone and PC, script by script
- [docs/modding/README.md](docs/modding/README.md): making mods for the campaign

## Rights

ROGUE DUELING is an unofficial fan project, not made or endorsed by Konami. Yu-Gi-Oh! cards, characters, artwork and music
belong to their respective owners. [assets/CREDITS.md](assets/CREDITS.md) names the people and sources behind the game.

The game's own code and data are in the public domain under [CC0 1.0](LICENSE).

CC0 doesn't cover third-party material in this repository. That material keeps its own terms:

- **The rules engine:** the Project Ignis (EDOPro) engine (the ocgcore-wasm package the build puts in `android/web/vendor/`) is AGPL-3.0, and the ocgcore-wasm wrapper around it is MIT. `runtime/notices/` holds the bundled third-party notices.
- **Card scripts and EDOPro resources:** the Lua scripts in `third_party/CardScripts/` (and the generated `runtime/script/` and `android/web/public/scripts.json`), this game's edits of them in `card-scripts/`, the card databases in `third_party/BabelCDB/` (and the generated `runtime/expansions/`), and the textures and sounds in `runtime/`, come from Project Ignis/EDOPro and keep their own licenses. The game's own scripts (`card-scripts/custom/` and `card-scripts/rogue-rng.lua`) are CC0.
- **Reference AI sources:** the WindBot executor files in `assets/data/ai-source/` keep their original terms.
- **Pyodide** (`android/web/pyodide/`) is under the Mozilla Public License 2.0.
- **Konami and other rights holders:** Yu-Gi-Oh! card names, text, artwork, characters and music belong to their respective owners. See [assets/CREDITS.md](assets/CREDITS.md).
