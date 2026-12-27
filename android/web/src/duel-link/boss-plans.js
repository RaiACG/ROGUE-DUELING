// The bosses of the later eras (all-eras.js) play the deck of a planned one (ai/pilots/planned-decks.js) with its plan
// instead of the general CPU (user, 2026-12-27: "Let's start with bosses"). Bosses without such a deck keep theirs.
import { PLANNED_DECKS } from "../ai/pilots/planned-decks.js";
import { loadPlan } from "../ai/pilots/plans.js";

const MOST_COPIES = 3;
// A deck is played by its plan while this share of its cards is still the plan's: relics and curses may add some.
const PLANNED_SHARE = 0.8;
// deck: a planned deck. without: {card id: copies left out}, for the decks of more than 40 cards.
const BOSSES = {
  // Jaden Yuki: without the hand traps and the Neos package.
  "rd-gx-01": {
    deck: "plan-jaden-hero",
    without: {
      10186633: 2, // EN Shuffle
      10808715: 1, // Masked HERO Dusk Crow
      17955766: 1, // Neo-Spacian Aqua Dolphin
      213326: 1, // E - Emergency Call
      24299458: 3, // Forbidden Droplet
      30875635: 1, // Miracle Ejector
      40740224: 1, // Cross Keeper
      42141493: 3, // Mulcharmy Fuwalos
      58288218: 1, // Masked HERO Furnace
      66206748: 1, // Masked HERO Fountain
      75047173: 1, // Favorite Contact
      84192580: 3, // Mulcharmy Purulia
      94145021: 1, // Droll & Lock Bird
    },
  },
  "rd-gx-55": { deck: "plan-supreme-king-evil-hero" },
  // Yusei Fudo
  "rd-5ds-01": {
    deck: "plan-yusei-stardust-synchron",
    without: {
      27204311: 2, // Nibiru, the Primal Being
      52417194: 1, // Heavy Slump
      73642296: 1, // Ghost Belle & Haunted Mansion
      94145021: 1, // Droll & Lock Bird
    },
  },
  // Jack Atlas
  "rd-5ds-02": {
    deck: "plan-jack-red-dragon-archfiend",
    without: {
      42141493: 2, // Mulcharmy Fuwalos
      59438930: 2, // Ghost Ogre & Snow Rabbit
      94145021: 1, // Droll & Lock Bird
    },
  },
  "rd-5ds-17": { deck: "plan-paradox-malefic-world" },
  "rd-zexal-01": { deck: "plan-yuma-utopia" },
  "rd-zexal-04": { deck: "plan-nash-silent-honor-ark" }, // Shark, who is Nash
  "rd-zexal-07": { deck: "plan-kite-galaxy-eyes" },
  "rd-zexal-22": { deck: "plan-vector-umbral-horror" },
  "rd-arcv-01": { deck: "plan-yuya-odd-eyes" },
  "rd-arcv-05": { deck: "plan-declan-ddd" },
  "rd-arcv-06": { deck: "plan-yuto-phantom-knights" },
  "rd-vrains-01": { deck: "plan-playmaker-cyberse-code-talker" },
  "rd-vrains-02": { deck: "plan-soulburner-salamangreat" },
  "rd-vrains-05": { deck: "plan-varis-rokket" },
};

const plannedDeck = (key) =>
  PLANNED_DECKS.find(({ id }) => id === BOSSES[key]?.deck);
const fileName = (key) => `boss-${key}`;

// A boss's cards within the limits every opponent keeps to. cards: every card by its id. limits: {card name: how many
// copies a deck may play} for those with fewer than three.
export function bossDeck(key, cards, limits) {
  const { main, extra } = plannedDeck(key);
  const left = new Map(Object.entries(BOSSES[key].without ?? {}));
  const played = new Map();
  const stays = (id) => {
    const out = left.get(String(id)) ?? 0;
    if (out) {
      left.set(String(id), out - 1);
      return false;
    }
    const { name } = cards.get(id);
    const copies = (played.get(name) ?? 0) + 1;
    played.set(name, copies);
    return copies <= (limits[name] ?? MOST_COPIES);
  };
  return { main: main.filter(stays), extra: extra.filter(stays) };
}

// The .ydk files of all bosses' decks, [path, text], as a mod brings them.
export function bossDeckFiles(cards, limits) {
  return Object.keys(BOSSES).map((key) => {
    const { main, extra } = bossDeck(key, cards, limits);
    const lines = ["#main", ...main, "#extra", ...extra, "!side", ""];
    return [`decks/${fileName(key)}.ydk`, lines.join("\n")];
  });
}

// A boss stop's "decks" (game/run/run_timeline.py deck_for): {duelist: deck file}.
export const bossDecksOf = (duelists) =>
  Object.fromEntries(
    duelists.filter((key) => key in BOSSES).map((key) => [key, fileName(key)]),
  );

// Who plays the opponent's deck: {Plan, deck}, or null for the general CPU. key: the opponent's; main: what they play.
export async function bossPlan(key, main) {
  const deck = plannedDeck(key);
  if (!deck) return null;
  const known = new Set(deck.main);
  const planned = main.filter((id) => known.has(id)).length;
  if (planned < main.length * PLANNED_SHARE) return null;
  return { Plan: await loadPlan(deck.plan), deck };
}
