#!/usr/bin/env bash
# Options (set before this file runs). Colours take any tmux colour or a
# format such as '#{@my_colour}'.
#   @pane-notify-color-{done,failed,waiting}  badge colours (green, red, yellow)
#   @pane-notify-icon-{done,failed,waiting}   badge glyphs (●)
#   @pane-notify-color-status                 bell colour (yellow)
#   @pane-notify-icon-status                  bell glyph, with its trailing space ("🔔 ")
#   @pane-notify-sidebar-{text,subtle,muted,rule}
#                                             sidebar colours (default, default,
#                                             brightblack, brightblack)
#   @pane-notify-sidebar-selected             background of the selected sidebar
#                                             entry (auto = a shade of the
#                                             terminal's background)
#   @pane-notify-key                          prefix key for the sidebar (a); off = none
#   @pane-notify-auto-format                  on = add the badge and bell to the
#                                             status formats (on)
#   @pane-notify-sidebar                      on | off (off = no sidebar)
#   @pane-notify-bar-max                      notifications listed at once (10)
#   @pane-notify-sidebar-width                sidebar columns (30, at most a third of the window)
#   @pane-notify-desktop                      unfocused | always | off
#   @pane-notify-desktop-protocol             osc9 | osc777 | osc99
#   @pane-notify-when-visible                 on = notify even when watching
#   @pane-notify-rename                       on = name windows running Claude Code
#                                             or Pi after the session name (off)
#   @pane-notify-rename-fallback              window name format for other panes
#   @pane-notify-rename-<agent>-command       regex for the agent's process name
#                                             (claude: version or claude; pi: ^(pi|node)$)
#   @pane-notify-rename-<agent>-placeholder   name while the agent's session is unnamed
#                                             (claude, pi)
#   @pane-notify-rename-max                   truncate the session name to N characters
#                                             (0 = no limit)
#   In a rename option value, a comma or } outside #{...} must be written as
#   #, or #} (e.g. a{2#} in a regex)

get_opt() {
  local value
  value="$(tmux show-option -gqv "$1")"
  printf '%s' "${value:-$2}"
}

tmux_version() {
  local v major minor
  v="$(tmux -V)"
  v=${v#tmux }
  v=${v#next-}
  case $v in [0-9]*.[0-9]*) ;; *) echo 9999; return ;; esac
  major=${v%%.*}
  minor=${v#*.}
  minor=${minor%%[!0-9]*}
  echo $((major * 100 + minor))
}

version="$(tmux_version)"
if [ "$version" -lt 302 ]; then
  tmux display-message "pane-notify needs tmux 3.2 or later ($(tmux -V))"
  exit 0
fi
if [ "$version" -ge 308 ]; then
  tmux set-option -g @pane_notify_floating 1
else
  tmux set-option -gu @pane_notify_floating
fi

circle=$'\xe2\x97\x8f'
bell=$'\xf0\x9f\x94\x94 '

badge=""
for spec in "done:green" "failed:red" "waiting:yellow"; do
  IFS=: read -r state default_colour <<<"$spec"
  c="$(get_opt "@pane-notify-color-$state" "$default_colour")"
  i="$(get_opt "@pane-notify-icon-$state" "$circle")"
  tmux set-option -g "@pane_notify_color_$state" "$c"
  tmux set-option -g "@pane_notify_icon_$state" "$i"
  badge="${badge}#{?#{==:#{@pane_notify},${state}}, #[fg=${c}]${i},}"
done
tmux set-option -g @pane-notify-badge "$badge"

c="$(get_opt @pane-notify-color-status yellow)"
i="$(get_opt @pane-notify-icon-status "$bell")"
tmux set-option -g @pane-notify-status "#{?#{@pane_notify_count},#[fg=${c}]${i}#[default],}"

if [ "$(get_opt @pane-notify-auto-format on)" = on ]; then
  for o in window-status-format window-status-current-format; do
    v="$(tmux show-option -gwv "$o")"
    case $v in *@pane-notify-badge*) ;; *) tmux set-option -gw "$o" "$v#{E:@pane-notify-badge}" ;; esac
  done
  v="$(tmux show-option -gv status-right)"
  case $v in *@pane-notify-status*) ;; *) tmux set-option -g status-right "#{E:@pane-notify-status}$v" ;; esac
fi

# A title rule prints two tmux formats: one that is true when the pane runs
# the agent, and the window name for that pane. The first rule that matches
# names the window; @pane-notify-rename-fallback names the others.
title_rules=(claude pi)

title_of() {
  if [ "$max" -gt 0 ] 2>/dev/null; then
    printf '#{=%s;%s:pane_title}' "$max" "$1"
  else
    printf '#{%s:pane_title}' "$1"
  fi
}

# Claude Code sets the terminal title to its session name (/rename, --resume),
# or to "Claude Code" while the session is unnamed, behind one status mark
# (✳, or ◐/◑ while busy outside tmux). Until it sets one, the title is the
# host name. Its binary is named after its version (e.g. 2.1.325).
title_rule_claude() {
  local command_re placeholder strip unnamed
  command_re="$(get_opt @pane-notify-rename-claude-command '^([0-9]+\.[0-9]+\.[0-9]+|claude)$')"
  placeholder="$(get_opt @pane-notify-rename-claude-placeholder claude)"
  strip=$'s/^(\xe2\x9c\xb3|\xe2\x97\x90|\xe2\x97\x91) //'
  unnamed="#{||:#{||:#{==:#{pane_title},#{host}},#{==:#{pane_title},#{host_short}}},#{==:#{${strip}:pane_title},Claude Code}}"
  printf '%s\n' "#{m/r:${command_re},#{pane_current_command}}"
  printf '%s\n' "#{?${unnamed},${placeholder},$(title_of "$strip")}"
}

# Pi sets the title to "π - <session name> - <cwd basename>", or to
# "π - <cwd basename>" while the session is unnamed (/name, --name). Its
# process shows up as pi or as node, so a pane is only treated as Pi when its
# title also starts with "π - "; a plain node process keeps the fallback.
title_rule_pi() {
  local command_re placeholder mark=$'\xcf\x80'
  command_re="$(get_opt @pane-notify-rename-pi-command '^(pi|node)$')"
  placeholder="$(get_opt @pane-notify-rename-pi-placeholder pi)"
  printf '%s\n' "#{&&:#{m/r:${command_re},#{pane_current_command}},#{m/r:^${mark} - ,#{pane_title}}}"
  printf '%s\n' "#{?#{m/r:^${mark} - .* - ,#{pane_title}},$(title_of "s/^${mark} - (.*) - .*\$/\\1/"),${placeholder}}"
}

rename_format() {
  local format=$1 i match name
  for ((i = ${#title_rules[@]} - 1; i >= 0; i--)); do
    { IFS= read -r match; IFS= read -r name; } < <("title_rule_${title_rules[i]}")
    format="#{?${match},${name},${format}}"
  done
  printf '%s' "$format"
}

if [ "$(get_opt @pane-notify-rename off)" = on ]; then
  max="$(get_opt @pane-notify-rename-max 0)"
  tmux set-option -gw automatic-rename on
  tmux set-option -gw automatic-rename-format "$(rename_format \
    "$(get_opt @pane-notify-rename-fallback '#{?pane_in_mode,[tmux],#{pane_current_command}}#{?pane_dead,[dead],}')")"
fi

here="$(cd "$(dirname "$0")" && pwd)"
key="$(get_opt @pane-notify-key a)"
[ "$key" = off ] || tmux bind-key "$key" run-shell -b "'$here/scripts/notify.sh' sidebar-toggle '#{client_name}'"

follow="if-shell -F '#{?#{@pane_notify_busy},,#{@pane_notify_count}}' { run-shell -b \"'$here/scripts/notify.sh' bar-refresh\" }"
for hook in session-window-changed client-session-changed client-focus-in window-unlinked after-resize-pane \
            pane-exited after-kill-pane; do
  tmux set-hook -g "${hook}[78]" "$follow" 2>/dev/null
done
