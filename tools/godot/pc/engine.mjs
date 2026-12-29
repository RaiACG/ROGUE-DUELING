// Starts the rules engine of the app for PCs. pack_app.sh puts this into the app's web folder, beside the data files;
// android/godot/scripts/desktop.gd runs it with the app's own Node.
import { runNodeHost } from "./src/duel-link/node-host.js";

runNodeHost({
  data: new URL("./", import.meta.url),
  pyodide: new URL("./pyodide/", import.meta.url),
  onLeft: () => process.exit(),
});
