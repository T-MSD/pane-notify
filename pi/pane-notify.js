import { send as sendHook } from "../scripts/hook.js";

const send = (event) => sendHook("pi", event);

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
