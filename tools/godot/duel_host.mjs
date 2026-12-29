// The rules engine and CPU for the Godot duel screen when it is tried out on a computer: node tools/godot/duel_host.mjs
// Start it before or after the screen; it waits until the screen listens.
import { runNodeHost } from "../../android/web/src/duel-link/node-host.js";

runNodeHost({
  data: new URL("../../android/web/public/", import.meta.url),
  pyodide: new URL("../../android/web/pyodide/", import.meta.url),
});
