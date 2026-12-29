#!/bin/zsh
# The agent features: worktrees (new, the row, merge, close), send, the needs-you dot,
# tab colours, the running list, init and the skills library.
src="${0:A:h:h}"
base=$(mktemp -d /tmp/awf.XXXX); base=${base:A}
export HOME=$base/home TMUX_TMPDIR=$base/t SHELL=/bin/zsh; mkdir -p $HOME/stubs $HOME/.local/bin $TMUX_TMPDIR ~/code/a; unset TMUX; touch ~/.zshrc
export AGVIM_REAL_TMUX="$(command -v tmux)"; mkdir -p $HOME/stubs; cp "$src/tests/tmux-guard" $HOME/stubs/tmux; export PATH="$HOME/stubs:$PATH" # only this test's own servers, also if its folder goes
repo=$HOME/clone; mkdir -p $repo; (cd $src && git ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do [ -e "$f" ] && { mkdir -p "$repo/${f:h}"; cp -pR "$f" "$repo/$f"; }; done); git -C $repo init -q
ln -s $repo/bin/agvim ~/.local/bin/agvim; ln -s $repo/tmux/tmux.conf ~/.tmux.conf
for p in nvim lazygit; do print -l '#!/bin/zsh' '[[ "$*" == *--headless* ]] && exit 0' "exec -a $p sleep 1000" > ~/stubs/$p; chmod +x ~/stubs/$p; done
# An agent that shows what's typed into it, line by line, in a file.
# Named claude in ps, as the real one is, so AgVim sees it as Claude.
print -l '#!/bin/zsh' 'print -r -- "claude $*" >> ~/agent-args' "exec -a claude zsh -c 'while IFS= read -r l; do print -r -- \"\$l\" >> ~/claude-got; done'" > ~/stubs/claude; chmod +x ~/stubs/claude
# Freebuff keeps its chat's log open, so the stub does too.
print -l '#!/bin/zsh' 'print -r -- "freebuff $*" >> ~/agent-args' 'mkdir -p ~/fb/chats/${2:-fb-new}; exec 3>>~/fb/chats/${2:-fb-new}/log.jsonl; exec -a freebuff sleep 1000' > ~/stubs/freebuff; chmod +x ~/stubs/freebuff
print -l '#!/bin/zsh' 'print -r -- "${@[-1]}" >> ~/notified' > ~/stubs/osascript; chmod +x ~/stubs/osascript
# An agent without hooks: works (its screen changes) for eight seconds, then waits.
print -l '#!/bin/zsh' "exec -a kilo zsh -c 'for i in {1..80}; do print working \$i; sleep .1; done; exec -a kilo sleep 1000'" > ~/stubs/kilo; chmod +x ~/stubs/kilo
[ -n "$AGVIM_TEST_TMUX" ] && cp "$AGVIM_TEST_TMUX" ~/stubs/tmux
export PATH="$HOME/stubs:$HOME/.local/bin:$PATH"
git config --global user.email t@t; git config --global user.name t; git config --global init.defaultBranch main
(cd ~/code/a && git init -q && print one > f && git add f && git commit -qm one)
print 'set -g default-terminal xterm-256color' > ~/outer.conf
o() { tmux -L outer "$@"; }; b() { tmux -L projects "$@"; }
screen() { o capture-pane -p -t o | sed -E 's/ +$//'; }
upto() { local i; for i in {1..$1}; do eval "$2" && return; sleep .5; done; } # waits for a check, so a busy Mac doesn't fail it
agvim new ~/code/a -n A --no-open
o -f ~/outer.conf new-session -d -s o -x 140 -y 30 "agvim open -p A; sleep 300"; o set -g status off
upto 60 "b show -wv -t '=projects:=A' @colour 2>/dev/null | grep -q . && [ \$(tmux list-windows -t '=A' -F '#{@colour}' 2>/dev/null | sort -u | grep -c .) -ge 3 ]"; sleep 1

echo "--- colours"
tmux list-windows -t "=A" -F "#{@colour}" | sort -u | grep -c . | xargs echo "different tab colours:"
echo "bar colour: $(b show -wv -t '=projects:=A' @colour)"

echo "--- worktree"
agvim worktree fix-it -p A --agent none; sleep 1.5
echo "session: $(tmux has-session -t '=A-wt-fix-it' 2>/dev/null && echo 1 || echo 0) parent=$(tmux show -qv -t '=A-wt-fix-it:' @parent)"
d=$(cut -f3 $repo/saved-projects/.worktrees/A); echo "folder outside: ${d#$HOME/.local/share/agvim/worktrees/}"
echo "branch: $(git -C $d branch --show-current)"
screen | sed -n 3p | grep -c 'fix-it' | xargs echo "row shows it:"
screen | grep -c 'Worktree' | xargs echo "+ Worktree button:"
screen | tail -1 | grep -c '^  ⎇ fix-it │' | xargs echo "its tabs start with its branch:"
agvim worktree list -p A | cut -d' ' -f1-3
(cd $d && print two >> f && git commit -qam two)
o new-window -d -t 'o:' -n m "env -u TMUX agvim worktree merge -p A; sleep 30"; sleep 1.5
o capture-pane -p -t 'o:=m' | grep -c 'Merging fix-it into main' | xargs echo "merge asks:"; o send-keys -t 'o:=m' Enter; sleep 1.5
git -C ~/code/a log --oneline | wc -l | tr -d ' ' | xargs echo "commits in main after merge:"
agvim worktree close fix-it -p A </dev/null >/dev/null 2>&1; sleep .5
echo "closed: $(tmux has-session -t '=A-wt-fix-it' 2>/dev/null && echo 0 || echo 1) folder gone: $([ -d $d ] && echo 0 || echo 1)"
screen | tail -1 | grep -c '⎇' | xargs echo "main's tabs have no branch:"

echo "--- send"
tmux new-window -d -t '=A:' -n claude -c ~/code/a 'claude; true'; tmux set -w -t '=A:=claude' @agent claude; sleep .5
agvim send -p A 'hello agent'; sleep .3; tmux send-keys -t '=A:=claude' Enter; sleep .5
echo "agent got: $(cat ~/claude-got 2>/dev/null)"
print 'from a pipe' | agvim send -p A; sleep .3; tmux send-keys -t '=A:=claude' Enter; sleep .5
echo "agent got piped: $(tail -1 ~/claude-got 2>/dev/null)"
echo "shown after send: $(tmux display -p -t '=A:' '#W')"
# A program that isn't an agent, looked at last, doesn't get what's sent.
tmux new-window -d -t '=A:' -n pager 'cat'; sleep .5; tmux select-window -t '=A:=pager'; agvim _attention sync; sleep .3
echo "pager taken as agent: $([ "$(tmux show -qv -t '=A' @last-agent)" = "$(tmux display -p -t '=A:=pager' '#{window_id}')" ] && echo 1 || echo 0)"
agvim send -p A 'third'; sleep .3; tmux send-keys -t '=A:=claude' Enter; sleep .5
echo "sent past the pager to: $(tmux display -p -t '=A:' '#W') got: $(tail -1 ~/claude-got 2>/dev/null)"
tmux kill-window -t '=A:=pager'

echo "--- attention"
tmux select-window -t '=A:=nvim'; sleep .3
TMUX_PANE=$(tmux display -p -t '=A:=claude' '#{pane_id}') agvim _attention set done; sleep .3
echo "tab dot: $(tmux show -wqv -t '=A:=claude' @attention) bar state: $(b show -wqv -t '=projects:=A' @agent-state)"
tmux select-window -t '=A:=claude'; agvim _attention sync; sleep .3
echo "after looking: tab=$(tmux show -wqv -t '=A:=claude' @attention) state=$(tmux show -wqv -t '=A:=claude' @agent-state) bar=$(b show -wqv -t '=projects:=A' @agent-state)."
# PostToolUse (working) flips waiting back to working.
tmux select-window -t '=A:=nvim'; sleep .2
TMUX_PANE=$(tmux display -p -t '=A:=claude' '#{pane_id}') agvim _attention set waiting; sleep .2
w1="$(tmux show -wqv -t '=A:=claude' @agent-state)"
TMUX_PANE=$(tmux display -p -t '=A:=claude' '#{pane_id}') agvim _attention working; sleep .2
w2="$(tmux show -wqv -t '=A:=claude' @agent-state)"
echo "waiting->working: $w1->$w2"
TMUX_PANE=$(tmux display -p -t '=A:=claude' '#{pane_id}') agvim _attention set done; sleep .2
tmux select-window -t '=A:=claude'; agvim _attention sync; sleep .2
echo "mode=$(tmux display -p -t '=A:' '#{pane_in_mode}') bar mode=$(b display -p -t '=projects:' '#{pane_in_mode}')"

echo "--- notifications"
: > ~/notified
o send-keys -t o -H 1b 5b 4f; sleep .5 # focus out: AgVim isn't in front, so it notifies
echo "bar in front: $(b list-clients -F '#{client_flags}' | grep -c focused)"
# A single-shot redraw on an idle unhooked agent must NOT false-trigger a notification.
print -l '#!/bin/zsh' "exec -a qwen zsh -c 'sleep 1; print once; exec -a qwen sleep 1000'" > ~/stubs/qwen; chmod +x ~/stubs/qwen
tmux new-window -d -t '=A:' -n idle-qwen 'qwen; true'
tmux new-window -d -t '=A:' -n kilo 'kilo; true'
tmux new-window -d -t '=A:' -n hooked 'kilo; true'; tmux set -w -t '=A:=hooked' @hooked full
upto 40 "grep -q 'in A · kilo' ~/notified"; sleep 2
echo "agent without hooks: $(grep -c 'finished in A · kilo' ~/notified) with hooks: $(grep -c 'in A · hooked' ~/notified) idle false: $(grep -c 'idle-qwen' ~/notified)"
tmux kill-window -t '=A:=kilo'; tmux kill-window -t '=A:=hooked'; tmux kill-window -t '=A:=idle-qwen'

echo "--- agy title, hooks and notification jump"
: > ~/notified
tmux new-window -d -t '=A:' -n 'shell 9' 'sleep 1000'
agy_pane="$(tmux display -p -t '=A:=shell 9' '#{pane_id}')"
agy_win="$(tmux display -p -t '=A:=shell 9' '#{window_id}')"
# Initial idle must not notify or mark done.
out_title="$(printf '{"conversation_id":"agy-uuid-1","conversation_title":"Fix auth bug","agent_state":"idle"}' | TMUX_PANE="$agy_pane" agvim _attention agy-title)"
echo "agy title out: $out_title, label: $(tmux display -p -t "$agy_win" '#{E:@tab-label}'), idle state: $(tmux show -wqv -t "$agy_win" @agent-state)., sid: $(tmux show -pqv -t "$agy_pane" @agent-session)"
# Working -> waiting (tool_confirmation_pending) -> working -> idle (done)
printf '{"conversation_id":"agy-uuid-1","conversation_title":"Fix auth bug","agent_state":"thinking"}' | TMUX_PANE="$agy_pane" agvim _attention agy-title >/dev/null
s_work="$(tmux show -wqv -t "$agy_win" @agent-state)"
printf '{"conversation_id":"agy-uuid-1","conversation_title":"Fix auth bug","agent_state":"tool_use","tool_confirmation_pending":true}' | TMUX_PANE="$agy_pane" agvim _attention agy-title >/dev/null
s_wait="$(tmux show -wqv -t "$agy_win" @agent-state)"
printf '{"conversation_id":"agy-uuid-1","conversation_title":"Fix auth bug","agent_state":"working"}' | TMUX_PANE="$agy_pane" agvim _attention agy-title >/dev/null
printf '{"conversation_id":"agy-uuid-1","conversation_title":"Fix auth bug","agent_state":"idle"}' | TMUX_PANE="$agy_pane" agvim _attention agy-title >/dev/null
s_done="$(tmux show -wqv -t "$agy_win" @agent-state)"
echo "agy states: $s_work->$s_wait->$s_done, needs: $(grep -c 'needs you in A · Fix auth bug' ~/notified), done: $(grep -c 'finished in A · Fix auth bug' ~/notified)"
# Clicking the notification jumps straight to project, worktree and tab, clearing done.
b select-window -t '=projects:=agvim'; tmux select-window -t '=A:=nvim'; sleep .2
agvim _attention jump A "$agy_win"; sleep .3
echo "jumped: bar=$(b display -p -t '=projects:' '#W') win=$(tmux display -p -t '=A:' '#{window_id}') eq=$([ "$(tmux display -p -t '=A:' '#{window_id}')" = "$agy_win" ] && echo 1 || echo 0) cleared=$(tmux show -wqv -t "$agy_win" @agent-state)."
# Agent tab whose pane_current_command is zsh still shows its pane_title.
tmux select-pane -t '=A:=claude' -T '✳ My Claude Topic'
echo "zsh agent pane_title: $(tmux display -p -t '=A:=claude' '#{E:@tab-label}')"
tmux kill-window -t "$agy_win"
# Watcher survives agvim refresh.
agvim refresh >/dev/null 2>&1; sleep .5
wpid="$(b show -gqv @watch)"
echo "watch alive after refresh: $([ -n "$wpid" ] && kill -0 "$wpid" 2>/dev/null && echo 1 || echo 0)"
o send-keys -t o -H 1b 5b 49; sleep .3 # focus back in

echo "--- running"
tmux new-window -d -t '=A:' -n pager 'cat'; sleep .5
agvim agents --running --print | grep -c claude | xargs echo "running lists claude:"
agvim agents --running --print | grep -c cat | xargs echo "running lists pager:"
tmux kill-window -t '=A:=pager'

echo "--- init"
mkdir ~/code/r && print '[package]' > ~/code/r/Cargo.toml && print 'x' > ~/code/r/CLAUDE.md
agvim init ~/code/r; grep -c 'cargo test' ~/code/r/AGENTS.md | xargs echo "cargo test listed:"
echo "CLAUDE.md kept: $(cat ~/code/r/CLAUDE.md) GEMINI.md: $(cat ~/code/r/GEMINI.md)"
agvim init ~/code/r

echo "--- skills"
lib=~/mylib; mkdir -p $lib/commands $lib/skills/tidy; print 'Say hi.' > $lib/commands/hi.md; print -- '---\nname: tidy\n---\nTidy up.' > $lib/skills/tidy/SKILL.md
mkdir -p ~/.config/agvim; print -l "mine	$lib" > ~/.config/agvim/library
agvim skills add hi -C ~/code/a; agvim skills list -C ~/code/a
echo "skills -C first: $(agvim skills -C ~/code/a list | grep -c 'hi  (mine)')"
mkdir -p ~/code/a/.agents/skills/tidy; print old > ~/code/a/.agents/skills/tidy/OLD
agvim skills add tidy -C ~/code/a >/dev/null
echo "tidy nested: $([ -d ~/code/a/.agents/skills/tidy/tidy ] && echo 1 || echo 0)"
agvim skills remove tidy -C ~/code/a >/dev/null
echo "only that one: $(ls ~/code/a/.agents/*(N) ~/code/a/.agents/*/*(N) 2>/dev/null | grep -c tidy)"
agvim skills remove hi -C ~/code/a; echo "after remove: $(agvim skills list -C ~/code/a | wc -l | tr -d ' ')"

echo "--- each agent tab comes back as its own conversation"
mkdir -p ~/code/res; agvim new ~/code/res -n R --no-open; $repo/lib/project start R >/dev/null 2>&1; upto 40 "tmux has-session -t '=R' 2>/dev/null"
for t in one two; do tmux new-window -d -t '=R:' -n $t 'claude; exec zsh'; done; tmux new-window -d -t '=R:' -n fb 'freebuff --continue fb-old; exec zsh'; sleep 1
for t in one two; do printf '{"session_id":"sess-%s","prompt":"a, {b}"}' $t | TMUX_PANE=$(tmux display -p -t "=R:=$t" '#{pane_id}') agvim _attention clear; done
back() { : > ~/agent-args; $repo/lib/project start R >/dev/null 2>&1; upto 40 "grep -q freebuff ~/agent-args"; sleep 1; sed -E 's/ --settings [^ ]*//' ~/agent-args | LC_ALL=C sort | tr '\n' ','; echo; }
$repo/lib/project close R </dev/null >/dev/null 2>&1
echo "R saved: $(awk -F'\t' '$8 != "-" && $8 != "nvim" && $8 != "lazygit" { printf "%s=%s ", $2, $12 }' $repo/saved-projects/.tabs/R/tabs)"
echo "R back: $(back)"
$repo/lib/project close R </dev/null >/dev/null 2>&1; f=$repo/saved-projects/.tabs/R/tabs; cut -f1-11 $f > $f.n && mv $f.n $f # saved before AgVim kept ids
echo "R without ids: $(back)"

echo "--- closing a worktree keeps an edited .env"
(cd ~/code/a && print .env > .gitignore && print .env > .worktreeinclude && print SECRET=1 > .env && git add .gitignore .worktreeinclude && git commit -qm ignore)
agvim worktree envy -p A --agent none; sleep 1.5
d=$(awk -F'\t' '$2 == "envy" { print $3 }' $repo/saved-projects/.worktrees/A)
echo "env copied: $(cat $d/.env)"
echo "unchanged: $(agvim _worktree stat $d main)"
print SECRET=2 > $d/.env
echo "edited: $(agvim _worktree stat $d main)"
echo "stat by session: $(agvim _worktree stat A A-wt-envy)"
agvim worktree close envy -p A </dev/null >/dev/null 2>&1; echo "close without asking: rc=$? env kept: $(cat $d/.env 2>/dev/null)"

echo "--- external worktrees discovered automatically"
mkdir -p ~/ext-agent
git -C ~/code/a worktree add -q -b agent-feat ~/ext-agent/claude-wt main
git -C ~/code/a worktree add -q --detach ~/ext-agent/codex-wt/a main
upto 20 "screen | sed -n 3p | grep -q 'agent-feat' && screen | sed -n 3p | grep -q 'codex-wt'"
echo "ext branch shown: $(screen | sed -n 3p | grep -c 'agent-feat')"
echo "ext detached shown: $(screen | sed -n 3p | grep -c 'codex-wt')"
echo "ext lazy (not started): $(tmux has-session -t '=A-wt-agent-feat' 2>/dev/null && echo 1 || echo 0)"
echo "ext tagged: $(awk -F'\t' '$2 == "agent-feat" { print $6 }' $repo/saved-projects/.worktrees/A)"
# Stepping back from main wraps to the last worktree (the detached external one) and opens its session.
agvim _worktree click "" A w0; sleep .5
agvim _worktree step A -1; sleep 1.5
echo "stepped to detached: $(tmux list-clients -F '#{client_tty} #{session_name}' | awk -v t="$(b display -p -t '=projects:=A' '#{pane_tty}')" '$1 == t { print $2 }')"
# Removing the external worktree externally drops it from the row and returns to main.
git -C ~/code/a worktree remove --force ~/ext-agent/codex-wt/a
upto 20 "! screen | sed -n 3p | grep -q 'codex-wt'"
echo "ext removed gone: $(screen | sed -n 3p | grep -c 'codex-wt')"
echo "returned to main: $(tmux list-clients -F '#{client_tty} #{session_name}' | awk -v t="$(b display -p -t '=projects:=A' '#{pane_tty}')" '$1 == t { print $2 }')"
git -C ~/code/a worktree remove --force ~/ext-agent/claude-wt
upto 20 "! screen | sed -n 3p | grep -q 'agent-feat'"
echo "ext branch gone: $(screen | sed -n 3p | grep -c 'agent-feat')"
# Many worktrees overflow: < / > markers appear and stepping scrolls active one into view.
for i in 1 2 3 4 5 6; do
  git -C ~/code/a worktree add -q -b "long-agent-branch-name-0$i" ~/ext-agent/wt-$i main
done
agvim _worktree sync A --render; sleep .5
echo "overflow right marker: $(screen | sed -n 3p | grep -c ' > ')"
agvim _worktree step A -1; sleep 1
echo "scrolled to last: $(screen | sed -n 3p | grep -c 'long-agent-branch-name-06') left marker: $(screen | sed -n 3p | grep -c ' < ')"
for i in 1 2 3 4 5 6; do git -C ~/code/a worktree remove --force ~/ext-agent/wt-$i; done
agvim _worktree sync A --render

echo "--- a submodule copied out of its repo"
mkdir -p ~/code/sub ~/code/plain; print 'gitdir: ../../.git/modules/x/sub' > ~/code/sub/.git
agvim new ~/code/sub -n S --no-open >/dev/null; agvim new ~/code/plain -n P --no-open >/dev/null
echo "broken link: $(agvim worktree x -p S --agent none 2>&1 </dev/null)"
echo "plain folder: $(agvim worktree x -p P --agent none 2>&1 </dev/null)"
o new-window -t 'o:' "agvim open -p S; sleep 300"
upto 20 "b show -wqv -t '=projects:=S' @wt 2>/dev/null | grep -q broken"
echo "row says so: $(b show -wqv -t '=projects:=S' @wt | grep -c 'broken .git link')"
o kill-server 2>/dev/null; b kill-server 2>/dev/null; tmux kill-server 2>/dev/null
