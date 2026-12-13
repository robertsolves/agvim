#!/bin/zsh
# A real Neovim with a slow-exiting child job (like an LSP or Copilot), restarted via
# :AgvimRefresh: VimLeave must release swapfiles before job teardown so the new server
# never hits W325 or leaves .swo files behind.
base=$(mktemp -d /tmp/awf.XXXX); base=${base:A}
export TMUX_TMPDIR=$base; unset TMUX
export AGVIM_REAL_TMUX="$(command -v tmux)"; mkdir -p $base/guard; cp "${0:A:h:h}/tests/tmux-guard" $base/guard/tmux; export PATH="$base/guard:$PATH"
mkdir -p $base/p $base/state $base/run
print -l '# alpha' > $base/p/a.md
print -l '# beta' > $base/p/b.md
cat > $base/stub-job.sh <<'SH'
#!/bin/sh
trap '' TERM HUP
sleep 4
SH
chmod +x $base/stub-job.sh
swap_dir="$base/state/nvim/swap"
upto() { local i; for i in {1..$1}; do eval "$2" && return; sleep .25; done; }

tmux -f /dev/null new-session -d -s n -x 120 -y 30 -c $base/p \
  -e TMPDIR=$base -e XDG_STATE_HOME=$base/state -e XDG_RUNTIME_DIR=$base/run \
  "nvim a.md; sleep 10"
upto 40 "ls $swap_dir 2>/dev/null | grep -q 'a\.md\.swp$'"
tmux send-keys -t n -l ":edit $base/p/b.md"; tmux send-keys -t n Enter
upto 20 "ls $swap_dir 2>/dev/null | grep -q 'b\.md\.swp$'"
# Start a slow-exiting child job so the old server stays alive past :restart's hand-off.
tmux send-keys -t n -l ":lua vim.fn.jobstart({ '$base/stub-job.sh' })"; tmux send-keys -t n Enter
sleep .4
old_pid="$(XDG_STATE_HOME=$base/state nvim --headless "+lua print(vim.fn.swapinfo(vim.fn.glob('$swap_dir/*b.md.swp')).pid or 0)" +qa 2>&1 | tail -1)"
print -r -- "before swp: $(ls $swap_dir 2>/dev/null | grep -c '\.swp$')"

tmux send-keys -t n -l ":silent! AgvimRefresh $base/refresh.vim"; tmux send-keys -t n Enter
new_pid=""
upto 40 "new_pid=\$(XDG_STATE_HOME=$base/state nvim --headless \"+lua print(vim.fn.swapinfo(vim.fn.glob('$swap_dir/*b.md.swp')).pid or 0)\" +qa 2>&1 | tail -1); [ -n \"\$new_pid\" ] && [ \"\$new_pid\" != 0 ] && [ \"\$new_pid\" != '$old_pid' ]"
sleep .5
screen="$(tmux capture-pane -p -t n)"
print -r -- "restarted: $([ -f $base/refresh.vim ] && [ -n "$old_pid" ] && [ "$old_pid" != 0 ] && [ -n "$new_pid" ] && [ "$new_pid" != 0 ] && [ "$new_pid" != "$old_pid" ] && echo 1 || echo 0)"
print -r -- "w325 on screen: $(print -r -- "$screen" | grep -c 'W325')"
print -r -- "swo after refresh: $(ls $swap_dir 2>/dev/null | grep -c '\.swo$')"
print -r -- "b swp after refresh: $(ls $swap_dir 2>/dev/null | grep -c 'b\.md\.swp$')"
# Reopening the hidden buffer must also stay clean.
tmux send-keys -t n -l ":edit $base/p/a.md"; tmux send-keys -t n Enter
sleep .5
print -r -- "w325 after reopen: $(tmux capture-pane -p -t n | grep -c 'W325')"
print -r -- "swo after reopen: $(ls $swap_dir 2>/dev/null | grep -c '\.swo$')"

tmux send-keys -t n -l ':qa!'; tmux send-keys -t n Enter; sleep .5
tmux kill-server 2>/dev/null
pkill -f "$base" 2>/dev/null || true
