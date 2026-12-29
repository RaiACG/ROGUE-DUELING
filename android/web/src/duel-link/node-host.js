// Runs the rules engine and CPU for the Godot duel screen in Node: on a computer that tries the game out
// (tools/godot/duel_host.mjs) and in the app for PCs (tools/godot/pc/engine.mjs). In the iOS app a web view does this.
import { readFile } from "node:fs/promises";
import { connect } from "node:net";
import { isAbsolute } from "node:path";
import { createInterface } from "node:readline";
import { fileURLToPath } from "node:url";
import { connectDuel } from "./connect-duel.js";

// Where android/godot/scripts/link.gd listens: JSON messages, one per line.
const PORT = 47811;
const RETRY_MS = 300;
const PATIENCE_MS = 120_000; // a screen that has not listened by then never will

// data, pyodide: the URLs of the folders with the game's data files and with Pyodide. onLeft: called when the screen
// is gone, or never came; without it, this waits for the next one.
export async function runNodeHost({ data, pyodide, onLeft }) {
  // The player's own files are asked for with their whole path, which on Windows looks like a URL.
  const readJson = async (name) =>
    JSON.parse(
      await readFile(isAbsolute(name) ? name : new URL(name, data), "utf8"),
    );
  // Pyodide's start-up reads its files with fetch, which Node only offers for the network.
  globalThis.fetch = async (file) =>
    new Response(await readFile(String(file).split("?")[0]));

  let socket = null;
  const receive = await connectDuel(
    readJson,
    (message) => socket.write(`${JSON.stringify(message)}\n`),
    fileURLToPath(pyodide),
  );

  const started = Date.now();
  function open() {
    let connected = false;
    socket = connect(PORT, "127.0.0.1", () => (connected = true));
    // An error (the screen is not there yet) also closes the socket, which tries again.
    createInterface({ input: socket })
      .on("line", (line) => receive(JSON.parse(line)))
      .on("error", () => {});
    socket.on("error", () => {});
    socket.on("close", () => {
      const gone = connected || Date.now() - started > PATIENCE_MS;
      if (gone && onLeft) onLeft();
      else setTimeout(open, RETRY_MS);
    });
  }
  open();
}
