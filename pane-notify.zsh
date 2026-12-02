# pane-notify: tell tmux when a long-running command finishes.
#
#   PANE_NOTIFY_MIN_SECONDS  only commands at least this long (default 10)
#   PANE_NOTIFY_IGNORE       first words that never notify (interactive tools);
#                            replaces notify.sh's default list

[[ -n $TMUX && -n $TMUX_PANE ]] || return 0

zmodload zsh/datetime
typeset -g _pane_notify_bin="${${(%):-%x}:A:h}/scripts/notify.sh"
typeset -g _pane_notify_cmd="" _pane_notify_start=""
: ${PANE_NOTIFY_MIN_SECONDS:=10}

_pane_notify_preexec() {
  _pane_notify_cmd=$1
  _pane_notify_start=$EPOCHREALTIME
}

_pane_notify_precmd() {
  local exit_status=$?
  [[ -n $_pane_notify_start ]] || return 0
  local elapsed=$(( EPOCHREALTIME - _pane_notify_start ))
  local cmd=$_pane_notify_cmd
  _pane_notify_start=""

  (( elapsed >= PANE_NOTIFY_MIN_SECONDS )) || return 0
  local -a ignore=()
  (( ${+PANE_NOTIFY_IGNORE} )) && ignore=(--ignore "${PANE_NOTIFY_IGNORE[@]}")

  "$_pane_notify_bin" process "$exit_status" "${elapsed%.*}" "$cmd" "${ignore[@]}" &!
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _pane_notify_preexec
precmd_functions=(_pane_notify_precmd ${precmd_functions:#_pane_notify_precmd})
