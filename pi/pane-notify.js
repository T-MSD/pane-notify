import { agentHook } from "../scripts/hook.js";

const hook = agentHook("pi");

export default function paneNotify(pi) {
  pi.on("agent_settled", async (event, ctx) => {
    if (!ctx.hasUI || event.aborted) return;
    hook.waiting();
  });

  pi.on("ui_prompt_start", async (event, ctx) => {
    if (!ctx.hasUI) return;
    hook.asking(event.title);
  });

  pi.on("input", async (event, ctx) => {
    if (ctx.hasUI && event.source !== "extension") hook.resumed();
    return { action: "continue" };
  });
}
