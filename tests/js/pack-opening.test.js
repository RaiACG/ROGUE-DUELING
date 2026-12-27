// The cards of a bought booster come out of its picture (android/godot/scripts/pack_opening.gd); other lists of cards
// have none.
import { expect, test } from "vitest";
import { goodsPicture } from "../../android/web/src/duel-link/campaign-items.js";
import { campaignScreen } from "../../android/web/src/duel-link/campaign-screens.js";

const CARDS = [89631139, 46986414];
const NEXT = ["show", "shop"];
const STATE = { content: { characters: [] } };
const screenOf = (opened) => campaignScreen(STATE, { opened });

test("a booster and a Deck know their wrapper", () => {
  expect(goodsPicture({ kind: "pack", id: "LOB" })).toBe("packs/LOB.jpg");
  expect(goodsPicture({ kind: "deck", art: "yugi" })).toBe("decks/yugi.jpg");
  expect(goodsPicture({ kind: "deck" })).toBeUndefined();
});

test("only bought cards come out of a pack", () => {
  const bought = { title: "NEW CARDS", cards: CARDS, next: NEXT };
  const opened = screenOf({ ...bought, pack: "packs/LOB.jpg" });
  expect(opened.pack).toBe("packs/LOB.jpg");
  expect(opened.sections[0].items.map((item) => item.id)).toEqual(CARDS);
  expect(screenOf(bought)).not.toHaveProperty("pack");
});
