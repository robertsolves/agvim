#!/bin/zsh
# keys.conf + lib/keys: single-file keybindings generate tmux, projects bar and kitty
# configs cleanly, override & unbind old keys live on refresh, and allocate slots for
# Cmd-only actions.
src="${0:A:h:h}"
base=$(mktemp -d /tmp/awf.XXXX); base=${base:A}
export HOME=$base/home TMUX_TMPDIR=$base/t SHELL=/bin/zsh; mkdir -p $HOME/stubs $HOME/.local/bin $TMUX_TMPDIR ~/code/a; unset TMUX; touch ~/.zshrc
export AGVIM_REAL_TMUX="$(command -v tmux)"; cp "$src/tests/tmux-guard" $HOME/stubs/tmux; export PATH="$HOME/stubs:$PATH"
repo=$HOME/clone; mkdir -p $repo; (cd $src && git ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do [ -e "$f" ] && { mkdir -p "$repo/${f:h}"; cp -pR "$f" "$repo/$f"; }; done); git -C $repo init -q
ln -s $repo/bin/agvim ~/.local/bin/agvim; ln -s $repo/tmux/tmux.conf ~/.tmux.conf
for p in nvim lazygit; do print -l '#!/bin/zsh' '[[ "$*" == *--headless* ]] && exit 0' "exec -a $p sleep 1000" > ~/stubs/$p; chmod +x ~/stubs/$p; done
export PATH="$HOME/stubs:$HOME/.local/bin:$PATH"
sock=$TMUX_TMPDIR/tmux-$(id -u); mkdir -m 700 -p $sock
tmux() { command "$AGVIM_REAL_TMUX" -S $sock/default "$@"; }
o() { command "$AGVIM_REAL_TMUX" -S $sock/outer "$@"; }
b() { command "$AGVIM_REAL_TMUX" -S $sock/projects "$@"; }
git config --global user.email t@t; git config --global user.name t; git config --global init.defaultBranch main
(cd ~/code/a && git init -q && print one > f && git add f && git commit -qm one)
print 'set -g default-terminal xterm-256color' > ~/outer.conf
upto() { local i; for i in {1..$1}; do eval "$2" && return; sleep .5; done; }

agvim new ~/code/a -n A --no-open
o -f ~/outer.conf new-session -d -s o -x 140 -y 30 "agvim open -p A; sleep 300"; o set -g status off
upto 60 "tmux has-session -t '=A' 2>/dev/null && [ \$(tmux list-windows -t '=A' | wc -l) -ge 3 ] && b list-clients 2>/dev/null | grep -q ."; sleep 1

echo "--- default generated files"
echo "generated files: $(ls ~/.config/agvim/keys/{tmux,projects,kitty}.conf 2>/dev/null | wc -l | tr -d ' ')"
echo "list shows sections: $(agvim keys | grep -cE '^\[(workspace|neovim)\]$')"
echo "default Alt-. cycles: $(tmux display -p -t '=A:' '#{window_index}')"
o send-keys -t o -H 1b 2e; sleep .5
echo "after default Alt-.: $(tmux display -p -t '=A:' '#{window_index}')"

echo "--- override workspace key + Cmd-only action + refresh"
cat > ~/.config/agvim/keys.conf <<'EOF'
item_next = Alt-n
item_prev = Cmd-k
EOF
agvim refresh >/dev/null 2>&1; sleep .5
echo "override shown: $(agvim keys | grep -c 'item_next.*Alt-n.*(override)')"
# Old Alt-. should be unbound now (no longer moves tabs).
before="$(tmux display -p -t '=A:' '#{window_index}')"
o send-keys -t o -H 1b 2e; sleep .5
after_old="$(tmux display -p -t '=A:' '#{window_index}')"
echo "old Alt-. unbound: $([ "$before" = "$after_old" ] && echo 1 || echo 0)"
# New Alt-n moves right.
o send-keys -t o -H 1b 6e; sleep .5
echo "new Alt-n works: $([ "$(tmux display -p -t '=A:' '#{window_index}')" != "$before" ] && echo 1 || echo 0)"
# Cmd-only item_prev allocated a hidden slot in kitty.conf and works through nested tmux.
wire="$(awk '/cmd\+k send_text all/ { print $NF }' ~/.config/agvim/keys/kitty.conf)"
echo "cmd-only slot allocated: $([ -n "$wire" ] && echo 1 || echo 0)"
cur="$(tmux display -p -t '=A:' '#{window_index}')"
o send-keys -t o -l "$(printf '%b' "$wire")"; sleep .5
echo "cmd-only slot works: $([ "$(tmux display -p -t '=A:' '#{window_index}')" != "$cur" ] && echo 1 || echo 0)"

echo "--- reset restores defaults"
agvim keys reset >/dev/null 2>&1; sleep .5
echo "override file gone: $([ ! -f ~/.config/agvim/keys.conf ] && echo 1 || echo 0)"
before="$(tmux display -p -t '=A:' '#{window_index}')"
o send-keys -t o -H 1b 2e; sleep .5
echo "default Alt-. restored: $([ "$(tmux display -p -t '=A:' '#{window_index}')" != "$before" ] && echo 1 || echo 0)"
echo "mode=$(tmux list-panes -a -F '#{pane_in_mode}' | sort -u | tr -d '\n') bar mode=$(b list-panes -a -F '#{pane_in_mode}' | sort -u | tr -d '\n')"

o kill-server 2>/dev/null; b kill-server 2>/dev/null; tmux kill-server 2>/dev/null
print $base
