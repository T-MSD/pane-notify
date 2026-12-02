# shellcheck shell=bash
# pane-notify: tell tmux when a long-running command finishes (bash 3.2+).
#
#   PANE_NOTIFY_MIN_SECONDS  only commands at least this long (default 10)
#   PANE_NOTIFY_IGNORE       first words that never notify (interactive tools);
#                            replaces notify.sh's default list
#
# Uses bash-preexec when it is loaded; otherwise a DEBUG trap (chained after
# any existing one) and PROMPT_COMMAND.

[[ -n $TMUX && -n $TMUX_PANE ]] || return 0

_pane_notify_bin="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/scripts/notify.sh"
_pane_notify_cmd="" _pane_notify_start="" _pane_notify_armed=""
: "${PANE_NOTIFY_MIN_SECONDS:=10}"

_pane_notify_now() {
  if [[ -n ${EPOCHSECONDS:-} ]]; then printf '%s' "$EPOCHSECONDS"; else date +%s; fi
}

_pane_notify_preexec() {
  _pane_notify_cmd=$1
  _pane_notify_start="$(_pane_notify_now)"
}

_pane_notify_precmd() {
  local exit_status=$? elapsed cmd
  local -a ignore=()
  [[ -n $_pane_notify_start ]] || return 0
  elapsed=$(( $(_pane_notify_now) - _pane_notify_start ))
  cmd=$_pane_notify_cmd
  _pane_notify_start=""

  (( elapsed >= PANE_NOTIFY_MIN_SECONDS )) || return 0
  if declare -p PANE_NOTIFY_IGNORE >/dev/null 2>&1; then
    ignore=(--ignore ${PANE_NOTIFY_IGNORE[@]+"${PANE_NOTIFY_IGNORE[@]}"})
  fi

  ( "$_pane_notify_bin" process "$exit_status" "$elapsed" "$cmd" ${ignore[@]+"${ignore[@]}"} >/dev/null 2>&1 & )
}

if declare -F __bp_preexec_invoke_exec >/dev/null; then
  preexec_functions+=(_pane_notify_preexec)
  precmd_functions=(_pane_notify_precmd "${precmd_functions[@]}")
else
  _pane_notify_debug() {
    [[ -n $_pane_notify_armed ]] || return 0
    case $BASH_COMMAND in _pane_notify_*) return 0 ;; esac
    _pane_notify_armed=""
    local line
    line="$(HISTTIMEFORMAT='' builtin history 1 2>/dev/null)"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line#*[[:space:]]}"
    line="${line#"${line%%[![:space:]]*}"}"
    _pane_notify_preexec "${line:-$BASH_COMMAND}"
  }
  _pane_notify_arm() { _pane_notify_armed=1; }

  _pane_notify_chain='
    _pane_notify_parts=()
    eval "_pane_notify_parts=($(trap -p DEBUG))"
    case ${_pane_notify_parts[2]:-} in
      *_pane_notify_debug*) ;;
      "") trap _pane_notify_debug DEBUG ;;
      *) trap "_pane_notify_debug; ${_pane_notify_parts[2]}" DEBUG ;;
    esac
    unset _pane_notify_parts'

  if [[ "$(declare -p PROMPT_COMMAND 2>/dev/null)" == "declare -a"* ]]; then
    [[ " ${PROMPT_COMMAND[*]} " == *" _pane_notify_precmd "* ]] ||
      PROMPT_COMMAND=(_pane_notify_precmd "${PROMPT_COMMAND[@]}" 'eval "$_pane_notify_chain"' _pane_notify_arm)
  else
    case ${PROMPT_COMMAND:-} in
      *_pane_notify_precmd*) ;;
      *) PROMPT_COMMAND="_pane_notify_precmd${PROMPT_COMMAND:+; $PROMPT_COMMAND}; eval \"\$_pane_notify_chain\"; _pane_notify_arm" ;;
    esac
  fi
fi
