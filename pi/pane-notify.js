import { spawn } from "node:child_process";
import { realpathSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const script = join(dirname(realpathSync(fileURLToPath(import.meta.url))), "..", "scripts", "notify.sh");

function send(hook) {
  try {
    const child = spawn(script, ["pi"], { stdio: ["pipe", "ignore", "ignore"] });
    child.on("error", () => {});
    child.stdin.on("error", () => {});
    child.stdin.end(JSON.stringify(hook));
  } catch {}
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
