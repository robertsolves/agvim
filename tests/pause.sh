#!/bin/zsh
# A real Neovim in a tab of its own: out of sight it is stopped with all it started, and
# shown again it goes on (lib/pause). One that's busy, or a shell's own, is left alone;
# closing a paused tab, or losing tmux, leaves nothing stopped behind.
src="${0:A:h:h}"
base=$(mktemp -d /tmp/awf.XXXX); base=${base:A}
export TMUX_TMPDIR=$base/t; mkdir -p $TMUX_TMPDIR $base/p $base/state $base/run $base/home; unset TMUX TMUX_PANE
export AGVIM_REAL_TMUX="$(command -v tmux)"; mkdir -p $base/guard; cp "$src/tests/tmux-guard" $base/guard/tmux; export PATH="$base/guard:$PATH"
# A copy of the repo: its scripts keep what they save in the copy, not in yours.
repo=$base/clone; mkdir -p $repo; (cd $src && git ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do [ -e "$f" ] && { mkdir -p "$repo/${f:h}"; cp -pR "$f" "$repo/$f"; }; done)
export AGVIM_PAUSE_AFTER=1 # seconds out of sight, not the 30 of the setting
print -l '# alpha' > $base/p/a.md; print -l '# beta' > $base/p/b.md
o() { tmux -L outer "$@"; }; b() { tmux -L projects "$@"; }
upto() { local i; for i in {1..$1}; do eval "$2" && return; sleep .25; done; }
stat_of() { ps -o stat= -p "$1" 2>/dev/null; }
stopped() { local n=0 p; for p in "$@"; do [[ "$(stat_of $p)" == T* ]] && n=$((n + 1)); done; print -r -- $n; }
alive() { local n=0 p; for p in "$@"; do [ -n "$(stat_of $p)" ] && n=$((n + 1)); done; print -r -- $n; }
# Long enough out of sight: the first look notes when, the second pauses.
out_of_sight() { $repo/lib/pause tick; sleep 1.6; $repo/lib/pause tick; sleep .3; }
# The Neovim of a tab, the server it runs, and a job of that server's, like a language server.
tree_of() { # tab, the job's sleep
  local tty="$(tmux display -p -t "$1" '#{pane_tty}')"
  tui="$(ps -t "${tty#/dev/}" -o pid=,comm= | awk '$2 ~ /nvim$/ { print $1; exit }')"
  embed="$(pgrep -P "$tui" | head -1)"
  job="$(pgrep -f "sleep $2" | head -1)"
}
window() { o -f /dev/null new-session -d -s o -x 120 -y 36 "env -u TMUX tmux -L projects attach -t '=projects'"; upto 40 "b list-clients 2>/dev/null | grep -q ."; sleep .5; }

# Project A: Neovim as a tab runs it, and a shell. Project B. The bar with a tab for each.
tmux -f /dev/null new-session -d -s A -n nvim -x 120 -y 30 -c $base/p \
  -e TMPDIR=$base -e XDG_STATE_HOME=$base/state -e XDG_RUNTIME_DIR=$base/run "nvim a.md; true"
tmux new-window -d -t '=A:' -n shell -c $base/p "zsh -f -i"
tmux new-session -d -s B -n shell "sleep 600"
b -f /dev/null new-session -d -s projects -n A -x 120 -y 34 "env -u TMUX tmux attach -t '=A'"
b new-window -d -t '=projects:' -n B "env -u TMUX tmux attach -t '=B'"
window
upto 80 "[ -n \"\$(tmux display -p -t '=A:=nvim' '#{@nvim-server}')\" ]"
tmux send-keys -t '=A:=nvim' -l ":lua vim.fn.jobstart({ '/bin/sleep', '4242' })"; tmux send-keys -t '=A:=nvim' Enter
upto 20 "pgrep -f 'sleep 4242' >/dev/null"
tree_of '=A:=nvim' 4242
print -r -- "Neovim, its server and a job: $(alive $tui $embed $job)"

echo "--- shown: it runs"
out_of_sight
print -r -- "shown, stopped: $(stopped $tui $embed $job)"

echo "--- another tab shown: paused, with all it started"
tmux select-window -t '=A:=shell'
$repo/lib/pause tick
print -r -- "just out of sight, stopped: $(stopped $tui $embed $job)"
sleep 1.6; $repo/lib/pause tick; sleep .3
print -r -- "out of sight, stopped: $(stopped $tui $embed $job) guards: $(pgrep -f "$repo/lib/pause guard " | wc -l | tr -d ' ')"
print -r -- "its tab's shell runs: $([[ "$(stat_of $(tmux display -p -t '=A:=nvim' '#{pane_pid}'))" == S* ]] && echo 1 || echo 0)"
$repo/lib/pause status | grep -cE 'Paused now: A · nvim \([0-9]+ processes\)' | xargs echo "status lists it:"
# What you type meanwhile waits for it.
tmux send-keys -t '=A:=nvim' -l 'ityped while paused'; tmux send-keys -t '=A:=nvim' Escape

echo "--- shown again: it goes on, from tmux's hook (lib/attention sync)"
tmux select-window -t '=A:=nvim'
$repo/lib/attention sync
print -r -- "shown again, stopped: $(stopped $tui $embed $job) guards: $(pgrep -f "$repo/lib/pause guard " | wc -l | tr -d ' ') marked: $(tmux display -p -t '=A:=nvim' '#{@paused}#{@pause-at}'):"
upto 12 "tmux capture-pane -p -t '=A:=nvim' | grep -q 'typed while paused'"
tmux capture-pane -p -t '=A:=nvim' | grep -c 'typed while paused' | xargs echo "typed meanwhile arrived:"

echo "--- another project shown on the bar"
b select-window -t '=projects:=B'
out_of_sight
print -r -- "other project, stopped: $(stopped $tui $embed $job)"
b select-window -t '=projects:=A'
$repo/lib/attention sync
print -r -- "its project again, stopped: $(stopped $tui $embed $job)"

echo "--- no window on the bar"
o kill-server; upto 20 "[ -z \"\$(b list-clients 2>/dev/null)\" ]"
out_of_sight
print -r -- "no window, stopped: $(stopped $tui $embed $job)"
window
$repo/lib/pause tick # also without a hook: the next look continues what's shown
print -r -- "window again, stopped: $(stopped $tui $embed $job)"

echo "--- switched off: what's paused goes on, and nothing more is"
tmux select-window -t '=A:=shell'
out_of_sight
before="$(stopped $tui $embed $job)"
AGVIM_PAUSE_AFTER=off $repo/lib/pause tick
print -r -- "off: stopped $before -> $(stopped $tui $embed $job)"
AGVIM_PAUSE_AFTER=off $repo/lib/pause tick; sleep 1.2; AGVIM_PAUSE_AFTER=off $repo/lib/pause tick
print -r -- "off, out of sight, stopped: $(stopped $tui $embed $job)"

echo "--- busy: a terminal running in it"
tmux select-window -t '=A:=nvim'; $repo/lib/pause sync
tmux send-keys -t '=A:=nvim' -l ':terminal sleep 300'; tmux send-keys -t '=A:=nvim' Enter
upto 20 "pgrep -f 'sleep 300' >/dev/null"
tmux select-window -t '=A:=shell'
out_of_sight
print -r -- "busy, stopped: $(stopped $tui $embed $job)"
tmux send-keys -t '=A:=nvim' 'C-\' C-n; tmux send-keys -t '=A:=nvim' -l ':bd!'; tmux send-keys -t '=A:=nvim' Enter
upto 20 "! pgrep -f 'sleep 300' >/dev/null"
sleep 1.2; $repo/lib/pause tick; sleep .3
print -r -- "terminal ended, stopped: $(stopped $tui $embed $job)"

echo "--- a Neovim started at a shell's prompt is that shell's job: left alone"
tmux select-window -t '=A:=shell'; $repo/lib/pause sync
tmux send-keys -t '=A:=shell' -l 'nvim b.md'; tmux send-keys -t '=A:=shell' Enter
upto 80 "[ -n \"\$(tmux display -p -t '=A:=shell' '#{@nvim-server}')\" ]"
shell_tty="$(tmux display -p -t '=A:=shell' '#{pane_tty}')"
own="$(ps -t "${shell_tty#/dev/}" -o pid=,comm= | awk '$2 ~ /nvim$/ { print $1; exit }')"
tmux select-window -t '=A:=nvim'; $repo/lib/pause sync
out_of_sight
print -r -- "a shell's own: found $(alive $own) stopped $(stopped $own) prompt taken back: $(tmux capture-pane -p -t '=A:=shell' | grep -c 'suspended')"
tmux send-keys -t '=A:=shell' -l ':qa!'; tmux send-keys -t '=A:=shell' Enter

echo "--- a paused tab closed: nothing stays stopped"
tmux select-window -t '=A:=shell'
out_of_sight
before="$(stopped $tui $embed $job)"
$repo/lib/tab end "$(tmux display -p -t '=A:=nvim' '#{window_id}')"
upto 40 "[ \"\$(alive $tui $embed $job)\" = 0 ]"
print -r -- "closed while paused: stopped $before, left: $(alive $tui $embed $job) guards: $(pgrep -f "$repo/lib/pause guard " | wc -l | tr -d ' ')"

echo "--- tmux gone while one is paused: its guard continues it, and it ends"
tmux new-window -d -t '=A:' -n nvim2 -c $base/p "nvim b.md; true"
upto 80 "[ -n \"\$(tmux display -p -t '=A:=nvim2' '#{@nvim-server}')\" ]"
tmux send-keys -t '=A:=nvim2' -l ":lua vim.fn.jobstart({ '/bin/sleep', '4343' })"; tmux send-keys -t '=A:=nvim2' Enter
upto 20 "pgrep -f 'sleep 4343' >/dev/null"
tree_of '=A:=nvim2' 4343
out_of_sight
before="$(stopped $tui $embed $job)"
b kill-server; tmux kill-server
upto 40 "[ \"\$(alive $tui $embed $job)\" = 0 ]"
print -r -- "tmux gone: stopped $before, left: $(alive $tui $embed $job) guards: $(pgrep -f "$repo/lib/pause guard " | wc -l | tr -d ' ')"

echo "--- the setting"
unset AGVIM_PAUSE_AFTER
export HOME=$base/home
$repo/bin/agvim pause | head -1
$repo/bin/agvim pause 45 | head -1
$repo/bin/agvim pause off
$repo/bin/agvim pause on | head -1
$repo/bin/agvim pause sometimes 2>&1

o kill-server 2>/dev/null
pkill -f "$base" 2>/dev/null || true
