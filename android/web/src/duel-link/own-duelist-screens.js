// The pages of the player's own duelist: what the build in use is made of, a page to choose each part, the other builds
// and the goals (own-duelist.js, game/run/own_duelist.py).
import { levelDescription } from "../campaign/challenge-level.js";
import {
  button,
  cardItem,
  personItem,
  relicItem,
  slotItem,
  wordItem,
} from "./campaign-items.js";
import { foundSections } from "./found-cards.js";
import { buildsOf, isPhoto, nameOf, ownId, pictureOf } from "./own-duelist.js";
import { chosenLevel, levelSection, startButton } from "./start-parts.js";

const RESOLVE = "duelists_resolve"; // duelists_resolve.KEY
const RANDOM_RELIC = "random"; // own_duelist.RANDOM_RELIC
const RANDOM_ART = 38723936; // Question
const NEW_BUILD_ART = 38723936; // Question
const show = (page) => ["show", page];
const change = (value) => ["own-duelist", value];
const cardsOf = ({ profile }) => buildsOf(profile).build.cards ?? [];
const relicOf = ({ profile }) => buildsOf(profile).build.relic ?? RANDOM_RELIC;

// The way to these pages from the list of duelists.
export function ownItem(state) {
  const { content, ownDuelist } = state;
  const id = ownId(content);
  if (id < 0) return [];
  return [
    personItem(content, id, {
      text: cardsOf(state).length
        ? ownDuelist.title || content.characters[id].theme
        : `Choose ${ownDuelist.slots} cards, a relic and a look`,
      send: show("own"),
    }),
  ];
}

const relicChoice = (content, key, more) =>
  key === RANDOM_RELIC
    ? {
        kind: "relic",
        id: key,
        name: "Random relic",
        text: "A different relic each run.",
        art: RANDOM_ART,
        ...more,
      }
    : relicItem(content, key, more);

function ownScreen(state, { choice }) {
  const { content, profile, run, ownDuelist } = state;
  const id = ownId(content);
  const level = chosenLevel(profile, id, choice);
  const cards = cardsOf(state);
  const { builds } = buildsOf(profile);
  return {
    title: content.characters[id].name.toUpperCase(),
    note: cards.length
      ? `Level ${level}: ${levelDescription(level)}`
      : `Choose the ${ownDuelist.slots} cards you start with. Boosters that fit them fill the rest of your Deck.`,
    hero: personItem(content, id, { text: ownDuelist.title }),
    sections: [
      {
        items: [
          wordItem("CARDS", { send: show("own-cards") }),
          wordItem("RELIC", { send: show("own-relic") }),
          wordItem("LOOK", { send: show("own-look") }),
          wordItem("NAME", { send: show("own-name") }),
        ],
      },
      {
        title: `Your cards  ·  ${cards.length} of ${ownDuelist.slots}`,
        slim: true,
        items: [
          ...cards.map((card) => cardItem(card)),
          ...Array(Math.max(ownDuelist.slots - cards.length, 0)).fill(
            slotItem(show("own-cards")),
          ),
        ],
      },
      {
        title: "Starting relics",
        items: [
          relicChoice(content, relicOf(state)),
          relicItem(content, RESOLVE),
        ],
      },
      levelSection(profile, id, level, (picked) => ["choose-start", picked]),
    ],
    buttons: [
      button(`BUILDS  ·  ${builds.length} saved`, show("own-builds")),
      button("GOALS", show("own-goals")),
      startButton(run, { character: id, level }, !cards.length),
    ],
    back: show("start"),
  };
}

function cardsScreen(state, { order }) {
  const { slots, mostCopies } = state.ownDuelist;
  const cards = cardsOf(state);
  const full = cards.length >= slots;
  const copiesOf = (id) => cards.filter((own) => own === id).length;
  const choose = (chosen, verb) => ({ send: change({ cards: chosen }), verb });
  return {
    title: "YOUR CARDS",
    note: `Choose up to ${slots} cards from the whole game, ${mostCopies} copies of one at most. Every run with this build starts with them.`,
    find: "order-find",
    text: order.find,
    sections: [
      {
        title: `YOUR CHOICE  ·  ${cards.length} OF ${slots}`,
        items: cards.map((id, at) =>
          cardItem(id, choose(cards.toSpliced(at, 1), "TAKE BACK")),
        ),
      },
      ...foundSections(state.finder, order, (id) =>
        cardItem(id, {
          owned: copiesOf(id),
          ...(full || copiesOf(id) >= mostCopies
            ? {}
            : choose([...cards, id], "CHOOSE")),
        }),
      ),
    ],
    buttons: [button("DONE", show("own"), { primary: true })],
    back: show("own"),
  };
}

// The relics from A to Z, a section for each letter: the page's button leads from one to the next.
function relicScreen(state) {
  const { content, ownDuelist } = state;
  const nameOfRelic = (key) => content.artifacts[key][0];
  const sorted = ownDuelist.relics.toSorted((a, b) =>
    nameOfRelic(a).localeCompare(nameOfRelic(b)),
  );
  const letters = Map.groupBy(sorted, (key) =>
    nameOfRelic(key)[0].toUpperCase(),
  );
  const choices = (keys) =>
    keys.map((key) =>
      relicChoice(content, key, {
        chosen: key === relicOf(state),
        send: change({ relic: key }),
        verb: "START WITH IT",
      }),
    );
  return {
    title: "STARTING RELIC",
    note: "Scroll through all of them and tap one to read what it does.",
    search: true,
    all: true,
    sections: [
      { items: choices([RANDOM_RELIC]) },
      ...[...letters].map(([title, keys]) => ({ title, items: choices(keys) })),
    ],
    back: show("own"),
  };
}

// Everybody a run can meet or be played with, each picture once.
function lookScreen({ content, profile }) {
  const looks = Map.groupBy(
    content.playable.filter((id) => id !== ownId(content)),
    (id) => content.characters[id].sprite,
  );
  // Godot removes the player's pictures that no build wears any more.
  const worn = buildsOf(profile).builds.map(({ look }) => look ?? "");
  const pick = (from, look) => ["pick-look", { from, worn, look }];
  return {
    title: "CHOOSE YOUR LOOK",
    note: "Use a picture of your own, or look like one of the duelists.",
    sections: [
      {
        items: [...looks.values()].map(([id]) =>
          personItem(content, id, { send: change({ look: id }) }),
        ),
      },
    ],
    // Godot opens the phone's pictures and answers with "own-duelist" (screens.gd).
    buttons: [
      button("FROM PHOTOS", pick("photos"), { primary: true }),
      button("PASTE", pick("clipboard")),
      ...(isPhoto(buildsOf(profile).build.look)
        ? [button("CROP", pick("crop", buildsOf(profile).build.look))]
        : []),
    ],
    back: show("own"),
  };
}

const nameScreen = ({ profile }) => ({
  title: "CHOOSE A NAME",
  note: "Your duelist carries it in every duel. It is also how you tell your builds apart.",
  find: "own-name",
  hint: "Type a name",
  text: buildsOf(profile).build.name ?? "",
  // Sends what is typed.
  buttons: [button("SAVE", ["own-name"], { primary: true, typed: true })],
  back: show("own"),
});

// Every build with its look; a tap plays it.
function buildsScreen({ content, profile, ownDuelist }) {
  const { builds, active, build } = buildsOf(profile);
  const cardsText = ({ cards = [] }) =>
    cards.length === 1 ? "1 card" : `${cards.length} cards`;
  return {
    title: "YOUR BUILDS",
    note: "Tap a build to play it. Each one keeps its own cards, relic, look and name.",
    sections: [
      {
        items: [
          ...builds.map((one, at) => ({
            kind: "person",
            id: at,
            name: nameOf(one),
            picture: pictureOf(one, content.pictures),
            text:
              at === active ? `In use  ·  ${cardsText(one)}` : cardsText(one),
            send: change({ play: at }),
          })),
          ...(builds.length < ownDuelist.mostBuilds
            ? [
                {
                  kind: "person",
                  id: "new",
                  name: "New build",
                  text: "Start from nothing",
                  art: NEW_BUILD_ART,
                  send: change({ add: true }),
                },
              ]
            : []),
        ],
      },
    ],
    buttons:
      builds.length > 1
        ? [
            button("DELETE THE BUILD IN USE", change({ delete: true }), {
              confirm: `"${nameOf(build)}" and its choices are deleted. A run you have started goes on.`,
            }),
          ]
        : [],
    back: show("own"),
  };
}

// What each goal gives, as the player reads it.
const REWARDS = {
  slot: () => "One more first card",
  title: (title) => `Title: ${title}`,
};

function goalsScreen({ ownDuelist }) {
  const { goals, resolve, title, titles } = ownDuelist;
  return {
    title: "GOALS",
    note: "Only runs played as your own duelist count.",
    stats: [["RUNS WON", resolve.wins]],
    sections: [
      {
        title: `Goals  ·  ${goals.filter(({ value, target }) => value >= target).length} of ${goals.length}`,
        tasks: goals.map(({ text, kind, reward, value, target }) => ({
          text,
          reward: REWARDS[kind](reward),
          value,
          target,
        })),
      },
      ...(titles.length
        ? [
            {
              title: "Your titles  ·  tap one to wear it",
              items: titles.map((name) =>
                wordItem(name, {
                  chosen: name === title,
                  send: change({ title: name }),
                }),
              ),
            },
          ]
        : []),
      {
        title: "Duelist's Resolve  ·  grows with every step",
        tasks: resolve.steps.map(({ text, needs }) => ({
          text,
          reward: needs
            ? `${needs} ${needs === 1 ? "run" : "runs"} won`
            : "From the start",
          value: needs ? Math.min(resolve.wins, needs) : 1,
          target: needs || 1,
        })),
      },
    ],
    back: show("own"),
  };
}

const PAGES = {
  own: ownScreen,
  "own-cards": cardsScreen,
  "own-relic": relicScreen,
  "own-look": lookScreen,
  "own-name": nameScreen,
  "own-builds": buildsScreen,
  "own-goals": goalsScreen,
};

// The page called `page`, or nothing when it is none of these. chosen: {choice: the level tapped, order: the card search}.
export const ownPage = (page, state, chosen) =>
  ownId(state.content) < 0 ? undefined : PAGES[page]?.(state, chosen);

// The page after a choice: the cards are chosen one after another, a title is only worn.
export function afterChange(value) {
  if ("cards" in value) return "own-cards";
  return "title" in value ? "own-goals" : "own";
}
