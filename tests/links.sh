#!/bin/zsh
# Clickable links in kitty + double tmux: OSC 8 hyperlinks pass through both tmux
# servers to an xterm-kitty client, and kitty maps Cmd-click to open links even
# while tmux grabs the mouse.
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
b() { command "$AGVIM_REAL_TMUX" -S $sock/projects "$@"; }
git config --global user.email t@t; git config --global user.name t; git config --global init.defaultBranch main
(cd ~/code/a && git init -q && print one > f && git add f && git commit -qm one)
upto() { local i; for i in {1..$1}; do eval "$2" && return; sleep .25; done; }

agvim new ~/code/a -n A --no-open
"$repo/lib/keys" build >/dev/null 2>&1

# Start inner project session + outer projects bar using the repo's real configs,
# and attach an xterm-kitty PTY client directly to the projects bar.
tmux -f ~/.tmux.conf new-session -d -s A -x 120 -y 30 -c ~/code/a \
  "printf '\033]8;;https://example.com/agvim\033\\\\AgVim Link\033]8;;\033\\\\\n'; sleep 60"
b -f "$repo/tmux/projects.conf" new-session -d -s projects -n A -x 120 -y 30 \
  "TMUX= TERM=tmux-256color $AGVIM_REAL_TMUX -S $sock/default attach -t '=A'"
upto 20 "b capture-pane -p -H -t '=projects:A' 2>/dev/null | grep -q 'https://example.com/agvim'"

python3 - "$AGVIM_REAL_TMUX" "$sock/projects" <<'PY'
import os, pty, select, subprocess, sys, time
real_tmux, proj_sock = sys.argv[1], sys.argv[2]
pid, fd = pty.fork()
if pid == 0:
    os.environ["TERM"] = "xterm-kitty"
    os.execv(real_tmux, [real_tmux, "-S", proj_sock, "attach", "-t", "=projects"])
buf = b""
t0 = time.time()
while time.time() - t0 < 1.2:
    r, _, _ = select.select([fd], [], [], 0.1)
    if r:
        try:
            buf += os.read(fd, 65536)
        except OSError:
            break
    if b"https://example.com/agvim" in buf:
        break
feats = subprocess.check_output(
    [real_tmux, "-S", proj_sock, "list-clients", "-F", "#{client_termfeatures}"],
    text=True,
).strip()
os.close(fd)
try: os.kill(pid, 15)
except OSError: pass
try: os.waitpid(pid, 0)
except OSError: pass
print(f"bar features has hyperlinks: {1 if 'hyperlinks' in feats else 0}")
print(f"osc8 reached kitty: {1 if (b']8;' in buf and b'https://example.com/agvim' in buf) else 0}")
PY

# Verify kitty parses macos/kitty.conf (including kitty-keys.conf) and maps Cmd-click.
if command -v kitty >/dev/null 2>&1; then
  KITTY_CONFIG_DIRECTORY="$base/kitty" kitty +runpy "
from kitty.config import load_config
opts = load_config('$repo/macos/kitty.conf')
grabbed_open = any(ev.mods == 8 and ev.repeat_count == -1 and ev.grabbed and act == 'mouse_handle_click link' for ev, act in opts.mousemap.items())
ungrabbed_open = any(ev.mods == 8 and ev.repeat_count == -1 and not ev.grabbed and act == 'mouse_handle_click link' for ev, act in opts.mousemap.items())
grabbed_discard = any(ev.mods == 8 and ev.repeat_count == 1 and ev.grabbed and act == 'discard_event' for ev, act in opts.mousemap.items())
print(f'kitty cmd-click: open_grabbed={int(grabbed_open)} open_ungrabbed={int(ungrabbed_open)} discard_press={int(grabbed_discard)}')
"
fi

echo "mode=$(tmux list-panes -a -F '#{pane_in_mode}' | sort -u | tr -d '\n') bar mode=$(b list-panes -a -F '#{pane_in_mode}' | sort -u | tr -d '\n')"
b kill-server 2>/dev/null; tmux kill-server 2>/dev/null
print $base
