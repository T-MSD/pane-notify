import { spawn } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const script = join(dirname(fileURLToPath(import.meta.url)), "notify.sh");

function run(agent, event, text = "") {
  try {
    const child = spawn(script, [agent, event, String(text ?? "")], { stdio: "ignore" });
    child.on("error", () => {});
  } catch {}
}

export function agentHook(agent) {
  return {
    waiting: () => run(agent, "waiting"),
    asking: (message) => run(agent, "asking", message),
    approval: (detail) => run(agent, "approval", detail),
    resumed: () => run(agent, "resumed"),
  };
}
