// The bosses' own decks (android/web/src/duel-link/boss-plans.js): legal, no more than 40 cards, and played by their plan.
import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";
import {
  bossDeckFiles,
  bossDecksOf,
  bossPlan,
} from "../../android/web/src/duel-link/boss-plans.js";

const PUBLIC = new URL("../../android/web/public/", import.meta.url);
const readJson = (name) =>
  JSON.parse(readFileSync(new URL(name, PUBLIC), "utf8"));
const LEAST_CARDS = 30;
const MOST_CARDS = 40;
const MOST_EXTRA = 15;
const MOST_COPIES = 3;
const POT_OF_GREED = 55144522;

const cards = new Map(
  [...readJson("all-cards.json").cards, ...readJson("content.json").cards].map(
    (card) => [card.id, card],
  ),
);
const files = readJson("campaign-files.json");
const limits = JSON.parse(files["data/collector-banlist.json"]).names;
const numbers = (text) => (text.match(/^\d+/gm) || []).map(Number);
const decks = bossDeckFiles(cards, limits).map(([path, text]) => {
  const [main, extra] = text.split("#extra").map(numbers);
  return { key: /boss-(.*)\.ydk$/.exec(path)[1], main, extra };
});

describe.each(decks)("the deck of $key", ({ key, main, extra }) => {
  test("keeps to the limits of every opponent", () => {
    expect(main.length).toBeGreaterThanOrEqual(LEAST_CARDS);
    expect(main.length).toBeLessThanOrEqual(MOST_CARDS);
    expect(extra.length).toBeLessThanOrEqual(MOST_EXTRA);
    const copies = {};
    for (const id of [...main, ...extra]) {
      const { name } = cards.get(id);
      copies[name] = (copies[name] ?? 0) + 1;
      expect(copies[name], name).toBeLessThanOrEqual(
        limits[name] ?? MOST_COPIES,
      );
    }
  });

  test("is played by its plan, also with a card of a relic", async () => {
    const plan = await bossPlan(key, [...main, POT_OF_GREED]);
    expect(plan.Plan).toBeTypeOf("function");
  });
});

test("any other deck is left to the general CPU", async () => {
  const [{ key, main }] = decks;
  expect(await bossPlan(key, [...cards.keys()].slice(0, 40))).toBeNull();
  expect(await bossPlan("rd-gx-02", main)).toBeNull();
  expect(await bossPlan(undefined, main)).toBeNull();
});

test("a boss stop names the decks of its own bosses", () => {
  expect(bossDecksOf(["rd-gx-02", "rd-5ds-02"])).toEqual({
    "rd-5ds-02": "boss-rd-5ds-02",
  });
});
