// What the screen's card panel says about a card: its kind in one line, its values and its text without footnotes.
import {
  cardTypeLabel,
  displayCardText,
  monsterSubtypes,
  TYPE_MONSTER,
} from "../cards/card-inspection.js";
import { levelName } from "../duel/modern-field.js";
import { TYPE_LINK, TYPE_PENDULUM } from "../engine/modern-rules.js";

// The row of dashes that the database types between a Pendulum card's two effects.
const TYPED_LINE = /^-{5,}\s*\n/gm;

// "FIRE · Zombie · Level 3 · Tuner · Effect" for a monster, "Quick-Play Spell" for the rest.
const kindOf = (card) => {
  const type = Number(card.data?.type) || 0;
  const label = cardTypeLabel(card);
  if (!(type & TYPE_MONSTER)) return label;
  const scale = type & TYPE_PENDULUM ? `Scale ${card.data.lscale}` : "";
  return [
    card.attribute,
    card.race,
    `${levelName(card)} ${card.level}`,
    scale,
    ...monsterSubtypes(type),
    // A Link monster's rating says it already.
    type & TYPE_LINK ? "" : label.replace(" Monster", ""),
  ]
    .filter(Boolean)
    .join(" · ");
};

export const cardFacts = (code, card) => {
  if (!card)
    return { code, name: "", text: "", kind: "", atk: null, def: null };
  const type = Number(card.data?.type) || 0;
  const monster = type & TYPE_MONSTER;
  return {
    code,
    name: card.name,
    text: displayCardText(card.desc).replace(TYPED_LINE, ""),
    kind: kindOf(card),
    atk: monster ? card.atk : null,
    def: monster && !(type & TYPE_LINK) ? card.defense : null,
  };
};
