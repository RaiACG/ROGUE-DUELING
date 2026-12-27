// The line, values and text of the Godot screen's card panel (card-facts.js).
import fs from "node:fs";
import { expect, test } from "vitest";
import { cardFacts } from "../../android/web/src/duel-link/card-facts.js";

const { cards } = JSON.parse(
  fs.readFileSync("android/web/public/all-cards.json", "utf8"),
);
const facts = (name) => {
  const card = cards.find((one) => one.name === name);
  return cardFacts(card.id, card);
};

test("a monster's line names Attribute, Level or Rank, Scale and subtypes", () => {
  expect(facts("Odd-Eyes Pendulum Dragon").kind).toBe(
    "DARK · Dragon · Level 7 · Scale 4 · Pendulum · Effect",
  );
  expect(facts("Number 39: Utopia").kind).toBe(
    "LIGHT · Warrior · Rank 4 · Xyz",
  );
});

test("a Link monster has no DEF and a Spell no values", () => {
  expect(facts("Decode Talker")).toMatchObject({
    kind: "DARK · Cyberse · Link 3",
    atk: 2300,
    def: null,
  });
  expect(facts('"A Case for K9"')).toMatchObject({
    kind: "Continuous Spell",
    atk: null,
    def: null,
  });
});

test("no text carries the database's footnote or typed lines", () => {
  expect(cards.length).toBeGreaterThan(10000);
  for (const card of cards)
    expect(cardFacts(card.id, card).text).not.toMatch(
      /text is unofficial|-----/,
    );
});
