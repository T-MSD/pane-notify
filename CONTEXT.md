# pane-notify

Tells a tmux user which window needs their attention: a long command finished, or a coding agent is waiting for them.

## Language

### Notifications

**Entry**:
One unseen notification for one window, listed in the sidebar until the user sees it or removes it.
_Avoid_: notification (when the stored record is meant), item, row

**Badge**:
The coloured mark on a window in the status bar, showing the state of that window's entry.
_Avoid_: dot, indicator

**Bell**:
The status-bar mark shown while any entry is unseen.
_Avoid_: counter, alert

**Sidebar**:
The pane that lists entries and lets the user open or remove them.
_Avoid_: panel, bar

### Sources

**Shell hook**:
The zsh or bash code that reports a finished command to pane-notify.
_Avoid_: shell plugin, shell integration

**Ignore list**:
The programs whose commands never create an entry, matched on the first word after wrappers such as `sudo` or `env`.
_Avoid_: blocklist, exclusions

**Agent hook**:
The code that reports agent events from one coding agent (Claude Code, Codex, opencode, Pi) to pane-notify.
_Avoid_: agent plugin, integration

**Agent event**:
Something an agent did that pane-notify reacts to. It is one of: waiting, asking, approval, resumed.
_Avoid_: hook event (Claude's term), Stop, Notification, PermissionRequest, UserPromptSubmit

**Waiting**:
The agent finished its turn and is waiting for the user's input.

**Asking**:
The agent asks the user a question or shows a dialog, with a message.

**Approval**:
The agent asks permission to use a tool, with a detail naming what it wants to do.

**Resumed**:
The user sent the agent a prompt, so the window's entry is no longer needed.
_Avoid_: answered, prompted

### Window names

**Session name**:
The name a coding agent gives its session and shows in the terminal title.
_Avoid_: session title, title (the terminal title is a different thing)

**Title rule**:
One agent's way to recognise its pane and read its session name from the terminal title.
_Avoid_: rename rule, matcher
