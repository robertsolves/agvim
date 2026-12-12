# Restore ZDOTDIR before sourcing the user's .zshrc so nothing sees AgVim's folder.
_agvim_zdotdir="$AGVIM_USER_ZDOTDIR"
if [ -n "$AGVIM_HAD_ZDOTDIR" ]; then
  export ZDOTDIR="$_agvim_zdotdir"
else
  unset ZDOTDIR
fi
unset AGVIM_USER_ZDOTDIR AGVIM_HAD_ZDOTDIR
# /etc/zshrc ran while ZDOTDIR pointed here and defaulted HISTFILE / SHELL_SESSION_DIR
# into AgVim's repo; point them back to the user's real directory before their .zshrc runs.
[ "$HISTFILE" = "$AGVIM_LIB/zsh/.zsh_history" ] && HISTFILE="$_agvim_zdotdir/.zsh_history"
[ "$SHELL_SESSION_DIR" = "$AGVIM_LIB/zsh/.zsh_sessions" ] && SHELL_SESSION_DIR="$_agvim_zdotdir/.zsh_sessions"
[ -r "$_agvim_zdotdir/.zshrc" ] && source "$_agvim_zdotdir/.zshrc"
unset _agvim_zdotdir

# Inside AgVim's tmux, pass session-only hooks/title flags when starting agents
# by hand in a shell tab (matching lib/agents.tsv), without touching global configs.
if [ -n "$TMUX" ] && [ -n "$AGVIM_LIB" ]; then
  agy() {
    local a pass=1
    for a in "$@"; do
      case "$a" in
        --settings|--settings=*|-h|--help|-p|--print|--prompt|acp|agent|agents|changelog|conversations|help|install|login|logout|mcp|mic-serve|models|plugin|plugins|remote-control|update|usage)
          pass=0; break ;;
      esac
    done
    if [ "$pass" = 1 ] && [ -f "$AGVIM_LIB/agy-settings.json" ]; then
      command agy --settings "$AGVIM_LIB/agy-settings.json" "$@"
    else
      command agy "$@"
    fi
  }
  claude() {
    local a pass=1
    for a in "$@"; do
      case "$a" in
        --settings|--settings=*|-h|--help|-v|--version|-p|--print|mcp|plugin|update|doctor|config|install|migrate-installer|setup-token)
          pass=0; break ;;
      esac
    done
    if [ "$pass" = 1 ] && [ -f "$AGVIM_LIB/claude-settings.json" ]; then
      command claude --settings "$AGVIM_LIB/claude-settings.json" "$@"
    else
      command claude "$@"
    fi
  }
  codex() {
    local a pass=1
    for a in "$@"; do
      case "$a" in
        -h|--help|-V|--version|exec|login|logout|mcp|mcp-server|completion|apply|features|cloud)
          pass=0; break ;;
      esac
    done
    if [ "$pass" = 1 ]; then
      command codex -c tui.notifications=true -c tui.notification_method=bel "$@"
    else
      command codex "$@"
    fi
  }
fi
