import { realpathSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const shared = import(pathToFileURL(join(dirname(realpathSync(fileURLToPath(import.meta.url))), "..", "scripts", "hook.js")).href);

function send(event) {
  shared.then((m) => m.send("pi", event), () => {});
}

export default function paneNotify(pi) {
  pi.on("agent_settled", async (event, ctx) => {
    if (!ctx.hasUI || event.aborted) return;
    send({ hook_event_name: "Stop" });
  });

  pi.on("ui_prompt_start", async (event, ctx) => {
    if (!ctx.hasUI) return;
    send({ hook_event_name: "Notification", message: event.title });
  });

  pi.on("input", async (event, ctx) => {
    if (ctx.hasUI && event.source !== "extension") send({ hook_event_name: "UserPromptSubmit" });
    return { action: "continue" };
  });
}
