# Fallback for non-interactive login shells that skipped .zshrc.
if [ -n "$AGVIM_USER_ZDOTDIR" ]; then
  _agvim_zdotdir="$AGVIM_USER_ZDOTDIR"
  if [ -n "$AGVIM_HAD_ZDOTDIR" ]; then
    export ZDOTDIR="$_agvim_zdotdir"
  else
    unset ZDOTDIR
  fi
  unset AGVIM_USER_ZDOTDIR AGVIM_HAD_ZDOTDIR
  [ -r "$_agvim_zdotdir/.zlogin" ] && source "$_agvim_zdotdir/.zlogin"
  unset _agvim_zdotdir
fi
