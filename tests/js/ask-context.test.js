// A choice made while an effect resolves names the card it is for (AskContext.solving).
import { expect, test } from "vitest";
import { L, M } from "../../android/web/src/engine/duel.js";
import { AskContext } from "../../android/web/src/duel-link/ask-context.js";

const FIRST = 1;
const SECOND = 2;

function contextWithTwoLinks() {
  const engine = {
    cards: new Map([FIRST, SECOND].map((code) => [code, { desc: "Text" }])),
    description: () => "",
    name: (code) => `Card ${code}`,
  };
  const context = new AskContext(engine, String);
  [FIRST, SECOND].forEach((code, at) =>
    context.watch({
      type: M.CHAINING,
      code,
      location: L.SZONE,
      controller: 0,
      chain_size: at + 1,
    }),
  );
  return context;
}

test("the link that resolves is what a choice is for", () => {
  const context = contextWithTwoLinks();
  expect(context.solving).toBe(null);
  context.watch({ type: M.CHAIN_SOLVING, chain_size: 2 });
  expect(context.solving.name).toBe("Card 2");
  context.watch({ type: M.CHAIN_SOLVED, chain_size: 2 });
  expect(context.solving).toBe(null);
  context.watch({ type: M.CHAIN_SOLVING, chain_size: 1 });
  expect(context.solving.name).toBe("Card 1");
});

test("a relic that acts by itself is what its choice is for, until cards move", () => {
  const RELIC_HINT = 1800000000; // passives.py
  const engine = { aiModifiers: { relicFeedback: ["second_chance"] } };
  const context = new AskContext(engine, String);
  context.watch({
    type: M.HINT,
    hint_type: 2,
    player: 0,
    hint: BigInt(RELIC_HINT),
  });
  expect(context.asker().relic).toBe("second_chance");
  context.watch({ type: M.MOVE });
  expect(context.asker()).toBe(null);
});
