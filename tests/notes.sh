#!/bin/zsh
# The notes beside a tab: opened and collapsed by key and click, saved as you type and
# back with the project, copied on release and deleted with Delete, and never mistaken
# for the tab's own program.
src="${0:A:h:h}"
base=$(mktemp -d /tmp/awf.XXXX); base=${base:A}
real_nvim="$(command -v nvim)"
export HOME=$base/home TMUX_TMPDIR=$base/t SHELL=/bin/zsh; mkdir -p $HOME/stubs $HOME/.local/bin $HOME/.config $TMUX_TMPDIR ~/code/a; unset TMUX TMUX_PANE; touch ~/.zshrc
unset XDG_STATE_HOME XDG_CONFIG_HOME XDG_DATA_HOME XDG_CACHE_HOME
export AGVIM_REAL_TMUX="$(command -v tmux)"; cp "$src/tests/tmux-guard" $HOME/stubs/tmux; export PATH="$HOME/stubs:$PATH" # only this test's own servers, also if its folder goes
repo=$HOME/clone; mkdir -p $repo; (cd $src && git ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do [ -e "$f" ] && { mkdir -p "$repo/${f:h}"; cp -pR "$f" "$repo/$f"; }; done); git -C $repo init -q
ln -s $repo/bin/agvim ~/.local/bin/agvim; ln -s $repo/tmux/tmux.conf ~/.tmux.conf; ln -s $repo/nvim ~/.config/nvim
# The real Neovim for the notes only.
print -l '#!/bin/zsh' "[[ \"\$*\" == *notes.lua* ]] && exec $real_nvim \"\$@\"" '[[ "$*" == *--headless* ]] && exit 0' 'exec -a nvim sleep 1000' > ~/stubs/nvim
print -l '#!/bin/zsh' 'exec -a lazygit sleep 1000' > ~/stubs/lazygit
print -l '#!/bin/zsh' 'cat > ~/clip' > ~/stubs/pbcopy; print -l '#!/bin/zsh' 'cat ~/clip' > ~/stubs/pbpaste # never your clipboard
print -l '#!/bin/zsh' "exec -a claude zsh -c 'while IFS= read -r l; do print -r -- \"\$l\" >> ~/claude-got; done'" > ~/stubs/claude
chmod +x ~/stubs/*; export PATH="$HOME/stubs:$HOME/.local/bin:$PATH"
print 'set -g default-terminal xterm-256color' > ~/outer.conf
o() { tmux -L outer "$@"; }; b() { tmux -L projects "$@"; }
upto() { local i; for i in {1..$1}; do eval "$2" && return; sleep .3; done; }
panes() { tmux list-panes -t "=A:=$1" 2>/dev/null | wc -l | tr -d ' '; }
file() { print -r -- "$repo/saved-projects/.notes/$(tmux show -wqv -t "=A:=$1" @notes).md"; }
text() { tr '\n' '|' < "$(file "$1")" 2>/dev/null; }
notes_pane() { tmux list-panes -t "=A:=$1" -F '#{?#{@notes-pane},#{pane_id},}' | grep .; }
key() { o send-keys -t o -H 1b 4e; } # Alt-Shift-N
type_in() { o send-keys -t o -l "$1"; sleep .4; }
mouse() { o send-keys -t o -l $'\e[<'"$1;$2;$3$4"; sleep .15; } # button, column, row, M or m
ready() { upto 40 "tmux capture-pane -p -t \$(notes_pane '$1') 2>/dev/null | grep -q Notes"; sleep .5; }

agvim new ~/code/a -n A --no-open
o -f ~/outer.conf new-session -d -s o -x 140 -y 30 "agvim open -p A; sleep 300"; o set -g status off
upto 60 "tmux has-session -t '=A' 2>/dev/null && [ \$(tmux list-windows -t '=A' | wc -l) -ge 3 ] && b list-clients 2>/dev/null | grep -q ."; sleep 1
tmux select-window -t '=A:=shell 1'; sleep .5

echo "--- open, type, collapse"
echo "collapsed at first: $(panes 'shell 1')"
key; upto 20 '[ $(panes "shell 1") = 2 ]'; ready 'shell 1'
echo "opened by key: $(panes 'shell 1') width: $(tmux display -p -t "$(notes_pane 'shell 1')" '#{pane_width}')"
type_in 'fix the login'; type_in $'\r'; type_in 'ask about tests'
echo "saved as typed: $(text 'shell 1')"
echo "only yours: $(stat -f %Lp "$(file 'shell 1')")"
key; upto 20 '[ $(panes "shell 1") = 1 ]'
echo "collapsed by key: $(panes 'shell 1') main left: $(tmux show -wqv -t '=A:=shell 1' @main)."
col=$(o capture-pane -p -t o | tail -1 | awk '{ print index($0, "Notes") }')
echo "button shown: $(( col > 0 ))"
mouse 0 137 30 M; mouse 0 137 30 m; upto 20 '[ $(panes "shell 1") = 2 ]'; ready 'shell 1'
echo "opened by click: $(panes 'shell 1') text back: $(o capture-pane -p -t o | grep -c 'ask about tests')"

echo "--- the mouse and vim"
scr=$(o capture-pane -p -t o); row=$(print -r -- "$scr" | grep -n 'fix the login' | cut -d: -f1)
left=$(tmux display -p -t "$(notes_pane 'shell 1')" '#{pane_left}')
x=$((left + 1 + 2 + 4)) # after the margin and "fix ": "the "
mouse 0 $x $row M; mouse 32 $((x + 1)) $row M; mouse 32 $((x + 3)) $row M; mouse 0 $((x + 3)) $row m; sleep .4
echo "copied on release: [$(cat ~/clip 2>/dev/null)]"
o send-keys -t o BSpace; sleep .5
echo "deleted: $(text 'shell 1') still copied: [$(cat ~/clip)]"
o send-keys -t o Escape; sleep .3; type_in 'Gdd'; echo "vim dd: $(text 'shell 1')"
type_in 'u'; echo "vim undo: $(text 'shell 1')"
type_in 'ojk'; type_in 'inext'; echo "vim insert: $(text 'shell 1')"
o send-keys -t o C-h; sleep .5
echo "Ctrl-h goes back: $(tmux display -p -t '=A:' '#{?#{@notes-pane},notes,main}')"

echo "--- each tab its own"
tmux select-window -t '=A:=lazygit'; sleep .4; key; upto 20 '[ $(panes lazygit) = 2 ]'; ready lazygit
type_in 'only here'; echo "lazygit: $(text lazygit) shell: $(text 'shell 1')"
key; upto 20 '[ $(panes lazygit) = 1 ]'
tmux select-window -t '=A:=nvim'; sleep .4; key; upto 20 '[ $(panes nvim) = 2 ]'; ready nvim; id=$(tmux show -wqv -t '=A:=nvim' @notes)
key; upto 20 '[ $(panes nvim) = 1 ]'; upto 10 '[ -z "$(tmux show -wqv -t "=A:=nvim" @notes)" ]'
echo "nothing typed, nothing kept: $([ -e "$repo/saved-projects/.notes/$id.md" ] && echo 0 || echo 1)"

echo "--- :q cleans up and restores layout"
tmux select-window -t '=A:=lazygit'; sleep .4
tmux split-window -v -t '=A:=lazygit' 'sleep 500'; sleep .4
before_layout="$(tmux display -p -t '=A:=lazygit' '#{window_layout}')"
key; upto 20 '[ $(panes lazygit) = 3 ]'; ready lazygit
o send-keys -t o Escape; sleep .2; o send-keys -t o -l ':q'; o send-keys -t o Enter
upto 20 '[ $(panes lazygit) = 2 ]'; upto 10 '[ -z "$(tmux show -wqv -t "=A:=lazygit" @main)" ]'
after_layout="$(tmux display -p -t '=A:=lazygit' '#{window_layout}')"
echo ":q cleaned up: $([ -z "$(tmux show -wqv -t '=A:=lazygit' @main)" ] && [ "$before_layout" = "$after_layout" ] && echo 1 || echo 0)"
tmux kill-pane -t "$(tmux list-panes -t '=A:=lazygit' -F '#{pane_id}' | tail -1)"; sleep .3

echo "--- an agent's tab stays the agent's"
tmux new-window -t '=A:' -n claude -c ~/code/a 'claude; true'; tmux set -w -t '=A:=claude' @agent claude; sleep .5
key; upto 20 '[ $(panes claude) = 2 ]'; ready claude; type_in 'a thought'
agvim send -p A 'hello agent'; sleep .4; o send-keys -t o Enter; sleep .5
echo "agent got: $(cat ~/claude-got 2>/dev/null) notes: $(text claude)"
tmux select-pane -t "$(notes_pane claude)"; sleep .3
echo "still an agent: $(agvim _running --print 2>&1 | grep -c 'claude .*files') label: $(tmux display -p -t '=A:=claude' '#{E:@main-cmd}')"
echo "split keeps its pane: $(m=$(tmux show -wqv -t '=A:=claude' @main); tmux split-window -v -t $m 'sleep 500'; sleep .4; tmux select-pane -t "$(notes_pane claude)"; sleep .3; [ "$(tmux show -wqv -t '=A:=claude' @main)" != $m ] && echo 1 || echo 0)"
tmux kill-pane -t "$(tmux show -wqv -t '=A:=claude' @main)"; sleep .8
echo "its pane gone, the other is it: $([ "$(tmux show -wqv -t '=A:=claude' @main)" = "$(tmux list-panes -t '=A:=claude' -F '#{?#{@notes-pane},,#{pane_id}}' | grep .)" ] && echo 1 || echo 0)"
kill $(tmux display -p -t "$(tmux show -wqv -t '=A:=claude' @main)" '#{pane_pid}'); pkill -f 'while IFS= read -r l' 2>/dev/null
upto 20 '! tmux list-windows -t "=A" -F "#W" | grep -qx claude'
echo "agent ended, tab closed: $(tmux list-windows -t '=A' -F '#W' | grep -cx claude)"
echo "listed when closed: $(agvim notes list | grep -c 'claude (closed): a thought')"

[ -z "$SHOW" ] || { tmux select-window -t '=A:=shell 1'; sleep .5; o capture-pane -p -t o > $SHOW; o capture-pane -pe -t o > $SHOW.ansi; }
echo "--- back with the project, collapsed"
tmux select-window -t '=A:=nvim'; sleep .4; key; upto 20 '[ $(panes nvim) = 2 ]'; ready nvim
tmux select-window -t '=A:=shell 1'; before=$(text 'shell 1'); echo "open while saving: $(panes 'shell 1')"
agvim _project save A; echo "saved panes: $(cut -f2 $repo/saved-projects/.tabs/A/tabs | tr '\n' ',')"
agvim close -p A >/dev/null 2>&1; sleep 1
echo "listed when stopped: $(agvim notes list | grep -c 'A · shell 1: fix')"
agvim open -p A </dev/null >/dev/null 2>&1; upto 40 "tmux has-session -t '=A' 2>/dev/null"; sleep 1.5
echo "panes after: $(panes 'shell 1') same notes: $([ "$(text 'shell 1')" = "$before" ] && echo 1 || echo 0)"
echo "empty notes not restored: $([ -z "$(tmux show -wqv -t '=A:=nvim' @notes)" ] && echo 1 || echo 0)"
agvim refresh >/dev/null 2>&1
echo "mode=$(tmux list-panes -a -F '#{pane_in_mode}' | sort -u | tr -d '\n') bar mode=$(b list-panes -a -F '#{pane_in_mode}' | sort -u | tr -d '\n')"
o kill-server 2>/dev/null; b kill-server 2>/dev/null; tmux kill-server 2>/dev/null
