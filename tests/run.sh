#!/bin/zsh
# tests/run.sh [name...]: every test here, on separate tmux servers in scratch folders.
# Nothing touches the running workspace or Homebrew. A test passes when its log has
# every line it expects; logs stay in the folder this prints.
here="${0:A:h}"
root="${here:h}"
export AGVIM_NO_SYSTEM=1
logs="$(mktemp -d /tmp/agvim-tests.XXXX)"

typeset -A expect=(
  full 'guard message: 1|^stopped|stub programs alive: 0|MARK-SHELL on screen: [1-9]|lazygit|agvim-kept|x on agvim: 0|deleted '
  app 'first run took|^ agvim|^  lazygit|click icon, running'
  menu 'open .*saved-projects|EXIT=0|Updated\.|couldn.t update|rc=1'
  name 'build server=1|build server named=1|while a program'
  bottom 'with few tabs: +2 -> +3'
  cli 'is now live|\(running\)|no such folder|not in a project|^worktree: branches|worktree help lines: [1-9]|last root removed, bytes left: 0$|agent tabs marked: 2|claude --continue got settings: 1|dash name: -dash named=1|delete no-tty rc=1|rename no-tty rc=1'
  close 'reopened:.*lazygit.*keep me.*c,|Rename a project|asks: 1|window-style back: bg|take it out of A|back at menu after rename: 1|rename message shown|in picker: 1|back at menu after Esc in picker: 1|Esc at menu leaves, exit 0: 1|^AgVim by Robert|continue while it exists: 1|open a shell row: 0|last row: . Exit|exit row leaves: 1|continue once deleted: 0'
  ai 'mode 600|key on screen: 0|url=http://localhost:9/v1/chat/completions model=m1 key=secret-custom|loaded minuet provider=openai_compatible accept fn=function|provider=claude url=nil model=claude-haiku-5-5 key=secret-claude-key|model=some/model key=secret-groq-key|use=off copilot=false minuet=false|use=copilot copilot=true minuet=false|no AI source called nope'
  ai-suggest 'request: Bearer test-key-123 model=test-model|on screen: 1|in the file: 1'
  ai-providers 'claude key-sent=1 shown=1 in-file=1|openai key-sent=1 shown=1 in-file=1|gemini key-sent=1 shown=1 in-file=1|deepseek key-sent=1 shown=1 in-file=1|mistral key-sent=1 shown=1 in-file=1|groq key-sent=1 shown=1 in-file=1'
  site 'title: 51|description: 15[0-9]|canonical = og:url: yes|structured data: valid|every FAQ answer is on the page: yes|sitemap lists the page: yes|files exist: yes|side by side: 0'
  autoupdate 'clean clone moved to: v1.1.0|message: Updated to v1.1.0|new version runs: v1.1.0|your changes kept: 1|off stays on: v1.0.0|offline still opens: yes|already current stays: v1.1.0'
  keep 'bar still up: 1|A still running: 1|same lazygit: 1|tabs once: nvim,lazygit,shell 1,$|late tab saved: 1|bar tab kept: 1|A back: .*late tab|project closed from inside: session=0 bg=0|after crash: .*late tab|back to what.s running row: 1|shows off, still in the menu: 1|cursor on: > Keep terminals|setting off: 1|bar up: 0 A up: 0 scratch up: 1|adopted as tabs: 2|made before up: mine=1 shell7=1|B: nvim,lazygit,shell,shell, panes alive: 4|B after empty name: nvim,lazygit,shell,shell,|folder gone: agvim: B.s folder isn.t there: .*/code/b session=0 saved tabs kept: 1|folder back, tabs in: ~/code/b,$|^agvim,A,$|^agvim,A2,$'
  agents 'different tab colours: 3|session: 1 parent=A|folder outside: a/fix-it|row shows it: 1|\+ Worktree button: 1|its tabs start with its branch: 1|merge asks: 1|commits in main after merge: 2|closed: 1 folder gone: 1|main.s tabs have no branch: 0|agent got: hello agent|agent got piped: from a pipe|shown after send: claude|pager taken as agent: 0|sent past the pager to: claude got: third|env copied: SECRET=1|unchanged: from main · 0 files|edited: from main · 1 file ·|stat by session: from main · 1 file ·|close without asking: rc=2 env kept: SECRET=2|ext branch shown: 1|ext detached shown: 1|ext lazy \(not started\): 0|ext tagged: ext|stepped to detached: A-wt-codex-wt|ext removed gone: 0|returned to main: A$|ext branch gone: 0|overflow right marker: 1|scrolled to last: 1 left marker: 1|broken link: agvim: git can.t open .*/code/sub: its .git file points to .*/.git/modules/x/sub, which|plain folder: agvim: P isn.t a git repo|row says so: 1|tab dot: done bar state: done|after looking: tab= state= bar=\.|waiting->working: waiting->working|agent without hooks: 1 with hooks: 0 idle false: 0|agy title out: Fix auth bug, label: Fix auth bug, idle state: \., sid: agy-uuid-1|agy states: working->waiting->done, needs: 1, done: 1|jumped: bar=A win=@[0-9]+ eq=1 cleared=\.|zsh agent pane_title: My Claude Topic|watch alive after refresh: 1|mode=0 bar mode=0|running lists claude: 1|running lists pager: 0|cargo test listed: 1|CLAUDE.md kept: x GEMINI.md: @AGENTS.md|Nothing changed|hi  \(mine\)|skills -C first: 1|tidy nested: 0|only that one: 0|after remove: 0|R saved: one=sess-one two=sess-two fb=fb-old|R back: claude --resume sess-one,claude --resume sess-two,freebuff --continue fb-old,|R without ids: claude,claude --continue,freebuff --continue,'
  jump 'Ctrl-Space 1 2: 12$|Ctrl-Space 3: 3$|Ctrl-Space 1, wait: 1$|Cmd-1 Cmd-2: 12$|Cmd-3: 3$|Cmd-1 Cmd-0: 10$|lit at first: 30 $|Cmd-0: worktree worktree, lit: 3 $|then Cmd-2: A-wt-fix$|Cmd-0: project project, lit: 1 $|then Cmd-1: agvim$|Cmd-0: tab tab, lit: 30 $|then Cmd-2: 2 of |click a worktree: worktree worktree, lit: 3 $|click a project: project project, lit: 1 $|click a tab: tab tab, lit: 30 $|Cmd-Right tab: 2$|Cmd-Left tab: 1$|Cmd-Up area: worktree$|Cmd-Right wt 1: A-wt-fix$|Cmd-Right wt 2: A-wt-two$|Cmd-Right wt wrap: A$|Alt-\. wt: A-wt-fix$|Alt-, wt: A$|Cmd-Up area 2: project$|Cmd-Right proj: B$|Cmd-Left proj: A$|Cmd-Down area: worktree$|Cmd-Down area 2: tab$|prefix Up Right wt: A-wt-fix$|prefix b Left wt: A$|Cmd-O 1: agvim$|Cmd-O 2: A$|Cmd-B 3: A-wt-two$|numbers: project 1 worktree 1|tab numbers: 1|tab menu: rename 1 colour 1 move 0 close 0|project menu: rename 1 colour 1 move 0 close 0|shell right-click renamed: 1 subrow: 1 console: 1|shell cli renamed: 1 session: 1|renamed shell gone on exit: 0|project 2: A$|worktree 2: A-wt-fix$|fix has a \*: 1|order after Right: two,fix,$|order after Left: fix,two,$|\* after Escape: 0|A has a \*: 1|bar after Right: agvim,B,A,$|bar after Left: agvim,A,B,$|agvim stays first: agvim,A,B,$|renamed: agvim,Apple,B, session: 1 saved: 1|t2 after Right: 6 t2|renamed tab: renamed "q named=1|nothing typed keeps: renamed "q|Delete asks: 1|\* after another key: 0|eaten, typed: 0|^mode=0 bar mode=0$'
  keys 'generated files: 3|list shows sections: 2|after default Alt-\.: 2|override shown: 1|old Alt-\. unbound: 1|new Alt-n works: 1|cmd-only slot allocated: 1|cmd-only slot works: 1|override file gone: 1|default Alt-\. restored: 1|^mode=0 bar mode=0$'
  notes 'collapsed at first: 1|opened by key: 2 width: 46|saved as typed: fix the login.ask about tests.$|only yours: 600|collapsed by key: 1 main left: \.|button shown: 1|opened by click: 2 text back: 1|copied on release: \[the \]|deleted: fix login.ask about tests. still copied: \[the \]|vim dd: fix login.$|vim undo: fix login.ask about tests.$|vim insert: fix login.ask about tests.next.$|Ctrl-h goes back: main|lazygit: only here. shell: fix login|nothing typed, nothing kept: 1|:q cleaned up: 1|agent got: hello agent notes: a thought.$|still an agent: 1|split keeps its pane: 1|its pane gone, the other is it: 1|agent ended, tab closed: 0|listed when closed: 1|open while saving: 2|saved panes: nvim,lazygit,shell 1,$|listed when stopped: 1|panes after: 1 same notes: 1|empty notes not restored: 1|^mode=0 bar mode=0$'
  links 'bar features has hyperlinks: 1|osc8 reached kitty: 1|kitty cmd-click: open_grabbed=1 open_ungrabbed=1 discard_press=1|^mode=0 bar mode=0$'
  refresh 'before swp: 2|restarted: 1|w325 on screen: 0|swo after refresh: 0|b swp after refresh: 1|w325 after reopen: 0|swo after reopen: 0'
  pause 'Neovim, its server and a job: 3|shown, stopped: 0|just out of sight, stopped: 0|out of sight, stopped: 3 guards: 1|its tab.s shell runs: 1|status lists it: 1|shown again, stopped: 0 guards: 0 marked: :|typed meanwhile arrived: 1|other project, stopped: 3|its project again, stopped: 0|no window, stopped: 3|window again, stopped: 0|off: stopped 3 -> 0|off, out of sight, stopped: 0|busy, stopped: 0|terminal ended, stopped: 3|a shell.s own: found 1 stopped 0 prompt taken back: 0|closed while paused: stopped 3, left: 0 guards: 0|tmux gone: stopped 3, left: 0 guards: 0|paused after 45 seconds|keep running when you|usage: agvim pause'
  up 'brew upgrade neovim|brew upgrade --cask kitty|MasonToolsUpdateSync|install rc=0'
)
# Whatever this test left behind: only its own servers, by their socket files. Never
# tmux -L with a TMUX_TMPDIR that may not exist: tmux then quietly uses /tmp's, the
# real workspace, and kill-server stops it. Folders made before the test, maybe
# another run's, are left alone.
clean_up() {
  local d sock
  for d in /tmp/awf.*(N/); do
    (( ${before[(Ie)$d]} )) && continue
    for sock in "$d"/tmux-*/*(N=) "$d"/t/tmux-*/*(N=); do
      tmux -S "$sock" kill-server 2>/dev/null
    done
    pkill -f "${d:A}" 2>/dev/null
    rm -rf "$d"
  done
}

failed=0
tests=("$@")
[ $# -gt 0 ] || tests=(site full app menu name bottom cli close keep agents jump keys links notes refresh pause ai ai-suggest ai-providers autoupdate up)
if (( ${tests[(Ie)app]} )); then
  "$root/macos/bundle.sh" --app-only >/dev/null || { print -r -- "couldn't build the app"; exit 1; }
fi
before=(/tmp/awf.*(N/))
trap 'clean_up; exit 130' INT TERM
trap clean_up EXIT
for t in "${tests[@]}"; do
  [ -f "$here/$t.sh" ] && [ -n "$expect[$t]" ] || { print -r -- "FAIL $t (no such test)"; failed=1; continue; }
  # Bounded, so a test that hangs can't stop the rest. Its servers end with it.
  before=(/tmp/awf.*(N/))
  perl -e 'alarm 240; exec @ARGV' /bin/zsh "$here/$t.sh" >"$logs/$t.log" 2>&1 </dev/null
  rc=$?
  clean_up
  ok=1
  if [ "$rc" -eq 142 ]; then
    ok=0
    print -r -- "  $t: timed out after 240s"
  elif [ "$rc" -ne 0 ]; then
    ok=0
    print -r -- "  $t: exited with status $rc"
  fi
  for line in ${(s:|:)expect[$t]}; do
    grep -qE -- "$line" "$logs/$t.log" || { ok=0; print -r -- "  $t: missing: $line"; }
  done
  if [ "$ok" = 1 ]; then print -r -- "pass $t"; else print -r -- "FAIL $t ($logs/$t.log)"; failed=1; fi
done
trap - EXIT
print -r -- "logs: $logs"
exit $failed
