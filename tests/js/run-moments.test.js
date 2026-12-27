// What the run tells the Godot screen for its moments: the wrapper bought cards come out of (pack_opening.gd) and the
// relics the player has just gained (relic_gain.gd).
import { expect, test } from "vitest";
import { goodsPicture } from "../../android/web/src/duel-link/campaign-items.js";
import { CampaignHost } from "../../android/web/src/duel-link/campaign-host.js";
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

// A host whose Python only adds the relic that is bought.
function shopOf(artifacts) {
  const sent = [];
  const host = new CampaignHost({ send: (message) => sent.push(message) });
  const profile = { legacy: { picks: 0, cards: [] } };
  host.content = {
    artifacts: { sword: ["Sword", 0, "Cuts."] },
    characters: [],
    cards: [],
  };
  host.state = {
    profile,
    run: { artifacts, selected: [], pool: [], golden_cards: [], shop: [] },
  };
  host.command = async () => {
    const run = { ...host.state.run, artifacts: [...artifacts, "sword"] };
    host.state = { profile, run };
  };
  host.save = async () => {};
  host.page = "relics";
  return { host, sent };
}

test("a gained relic is told once, also a second copy", async () => {
  const { host, sent } = shopOf(["shield", "sword"]);
  await host.perform("buy", 0);
  host.show();
  host.show();
  const [first, again] = sent.filter(({ t }) => t === "screen");
  expect(first.gained).toMatchObject([{ name: "Sword", read: true }]);
  expect(again).not.toHaveProperty("gained");
});

test("the end of a run is told as won or as lost", () => {
  const endOf = (stage) => {
    const run = { ...shopOf([]).host.state.run, stage, character: 0 };
    const profile = { legacy: { picks: 0, cards: [] } };
    const characters = [{ name: "Seto Kaiba" }];
    const content = { characters, artifacts: {}, cards: [] };
    return campaignScreen({ content, profile, run }, {});
  };
  expect(endOf("complete")).toMatchObject({ won: true, lost: false });
  expect(endOf("gameover")).toMatchObject({ won: false, lost: true });
});
