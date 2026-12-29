// Whom each duel of a run may be against (android/web/src/duel-link/all-eras.js).
import { expect, test } from "vitest";
import { timelines } from "../../android/web/src/duel-link/all-eras.js";
import { CAST } from "../../android/web/src/duel-link/duelist-library.js";

const SUPREME_KING = "rd-gx-55";

test("the Supreme King waits only among the champions at the end", () => {
  for (const { stops } of timelines(CAST).timelines) {
    const his = stops.filter(({ opponents }) =>
      opponents?.includes(SUPREME_KING),
    );
    expect(his.length).toBeGreaterThan(0);
    expect(his.every(({ code, boss }) => code === "modern" && !boss)).toBe(
      true,
    );
  }
});
