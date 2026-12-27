// Fetches the scans of the cards whose artworks the relics and curses show, so that these come with the app
// (android/godot/scripts/card_art.gd). The game downloads by itself what is missing here.
//   node tools/godot/relic_scans.mjs OUTPUT_FOLDER
import { writeFile } from "node:fs/promises";
import { join } from "node:path";
import { CURSE_CARDS } from "../../android/web/src/duel-link/curse-cards.js";
import { RELIC_CARDS } from "../../android/web/src/duel-link/relic-cards.js";

const SOURCE = "https://images.ygoprodeck.com/images/cards";
const AT_ONCE = 6;
const TRIES = 3;
const PATIENCE = 20_000; // milliseconds

const folder = process.argv[2];
const waiting = [
  ...new Set([...Object.values(RELIC_CARDS), ...Object.values(CURSE_CARDS)]),
];
const missing = [];

async function fetchScan(card) {
  for (let attempt = 0; attempt < TRIES; attempt++) {
    try {
      const answer = await fetch(`${SOURCE}/${card}.jpg`, {
        signal: AbortSignal.timeout(PATIENCE),
      });
      if (answer.ok) return Buffer.from(await answer.arrayBuffer());
    } catch {
      // The connection failed: once more.
    }
  }
  return null;
}

async function work() {
  for (let card = waiting.pop(); card; card = waiting.pop()) {
    const scan = await fetchScan(card);
    if (scan) await writeFile(join(folder, `${card}.jpg`), scan);
    else missing.push(card);
  }
}

const wanted = waiting.length;
await Promise.all(Array.from({ length: AT_ONCE }, work));
console.log(`${wanted - missing.length} of ${wanted} relic scans`);
if (missing.length) console.warn(`Missing: ${missing.join(", ")}`);
