// Tries out the rules engine of the app for PCs without its screen: opens the roguelike, which starts its Python, and
// fails when no page of it comes back.
//   engine/node.exe tools/godot/pc/try_engine.mjs FOLDER_OF_THE_APP
import { spawn } from "node:child_process";
import { createServer } from "node:net";
import { join, resolve } from "node:path";
import { createInterface } from "node:readline";

const PORT = 47811;
const LIMIT = 120_000; // milliseconds

const engine = spawn(
  process.execPath,
  [join(resolve(process.argv[2]), "web", "engine.mjs")],
  { stdio: "inherit" },
);
function finish(text, code) {
  console.log(text);
  engine.kill();
  process.exit(code);
}
setTimeout(() => finish("The roguelike did not open in time.", 1), LIMIT);

createServer((socket) => {
  const send = (message) => socket.write(`${JSON.stringify(message)}\n`);
  createInterface({ input: socket }).on("line", (line) => {
    const message = JSON.parse(line);
    if (message.t === "ready") send({ t: "run", action: "open" });
    else if (message.t === "error") finish(message.text, 1);
    else if (message.t === "screen")
      finish(`The roguelike opens: ${message.title}`, 0);
  });
  send({ t: "hello", decks: [] });
}).listen(PORT, "127.0.0.1");
