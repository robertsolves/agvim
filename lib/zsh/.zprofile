_agvim_prev_zdotdir="$ZDOTDIR"
_agvim_user_zd="$AGVIM_USER_ZDOTDIR"
if [ -n "$AGVIM_HAD_ZDOTDIR" ]; then
  export ZDOTDIR="$_agvim_user_zd"
else
  unset ZDOTDIR
fi
[ -r "$_agvim_user_zd/.zprofile" ] && source "$_agvim_user_zd/.zprofile"
if [ -n "$ZDOTDIR" ] && [ "$ZDOTDIR" != "$_agvim_prev_zdotdir" ]; then
  export AGVIM_USER_ZDOTDIR="$ZDOTDIR"
  export AGVIM_HAD_ZDOTDIR=1
fi
export ZDOTDIR="$_agvim_prev_zdotdir"
unset _agvim_prev_zdotdir _agvim_user_zd
