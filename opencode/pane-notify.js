import { agentHook } from "../scripts/hook.js";

const hook = agentHook("opencode");

export const PaneNotify = async ({ client }) => {
  const busy = new Set();

  async function isSubagent(id) {
    try {
      const { data } = await client.session.get({ path: { id } });
      return Boolean(data?.parentID);
    } catch {
      return false;
    }
  }

  return {
    event: async ({ event }) => {
      const props = event.properties ?? {};
      switch (event.type) {
        case "session.status":
          if (props.status?.type !== "idle") busy.add(props.sessionID);
          else if (busy.delete(props.sessionID) && !(await isSubagent(props.sessionID))) {
            hook.waiting();
          }
          break;
        case "permission.asked":
          hook.approval(props.patterns?.join(", ") || props.permission);
          break;
        case "permission.updated":
          hook.approval(props.title || props.type);
          break;
        case "question.asked":
          hook.asking(props.questions?.[0]?.question);
          break;
      }
    },
    "chat.message": async ({ sessionID }) => {
      isSubagent(sessionID).then((subagent) => subagent || hook.resumed());
    },
  };
};
