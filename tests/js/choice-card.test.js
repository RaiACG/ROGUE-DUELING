// The card named above a choice (DuelHost.choose): one to be summoned takes over the heading for its materials, one that
// is only sent away does not (a recording, 2026-12-26: Nadir Servant's second choice bore the sent monster's name).
import { expect, test } from "vitest";
import { L } from "../../android/web/src/engine/duel.js";
import { DuelHost } from "../../android/web/src/duel-link/duel-host.js";

const FUSION = 41373230;
const SPELL = 1984618;
const HINTS = { summon: 509n, send: 504n }; // HINTMSG_SPSUMMON, HINTMSG_TOGRAVE

function headingAfter(hint) {
  const host = Object.create(DuelHost.prototype);
  host.engine = {
    cards: new Map([[FUSION, { desc: "Materials", type: "Fusion Monster" }]]),
    data: {},
    name: String,
    description: String,
  };
  host.move = { card: { code: SPELL } };
  host.readHint(hint);
  const prompt = { selects: [{ code: FUSION, location: L.EXTRA }] };
  host.choose(prompt, [0], () => true);
  return host.move.card.code;
}

test("a monster to be summoned heads the choice of its materials", () => {
  expect(headingAfter(HINTS.summon)).toBe(FUSION);
});

test("a monster sent to the Graveyard leaves the heading alone", () => {
  expect(headingAfter(HINTS.send)).toBe(SPELL);
});
