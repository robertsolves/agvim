-- The Neovim in a tab's notes panel (lib/notes): Vim's keys, markdown colours, and
-- nothing to wait for. Run with -u, so none of the plugins or language servers load.
vim.o.loadplugins = false
vim.g.mapleader = " "
vim.opt.rtp:prepend(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h"))
local keys = require "configs.keys" -- keys.conf, so jk and Ctrl-h are yours here too

local o = vim.o
o.mouse = "a"
o.clipboard = "unnamedplus" -- y and p are the Mac's clipboard, as in the main Neovim
o.termguicolors = true
o.wrap = true
o.linebreak = true
o.breakindent = true
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.ignorecase = true
o.smartcase = true
o.laststatus = 0
o.signcolumn = "yes:1" -- a margin, so the text isn't against the border
o.cmdheight = 0
o.showmode = false
o.fillchars = "eob: "
o.shortmess = o.shortmess .. "FWIcs"
o.swapfile = false
o.backup = false
o.writebackup = false
o.fsync = false
o.autoread = true
o.undofile = true
o.undodir = vim.fn.stdpath "state" .. "/agvim-notes-undo"
vim.fn.mkdir(o.undodir, "p", "0700")

-- The panel's own background (lib/notes sets it on the pane).
for _, group in ipairs { "Normal", "NormalNC", "EndOfBuffer", "SignColumn" } do
  vim.api.nvim_set_hl(0, group, {})
end
vim.api.nvim_set_hl(0, "WinBar", { fg = "#7f858e" })
vim.api.nvim_set_hl(0, "WinBarNC", { fg = "#7f858e" })
vim.api.nvim_set_hl(0, "Visual", { bg = "#3a4a63" })

local pane = vim.env.TMUX_PANE

-- Saved shortly after changes (debounced so typing never blocks on disk I/O),
-- and immediately when leaving insert mode, losing focus, or exiting.
local save_timer = vim.uv.new_timer()
local function save()
  if save_timer and not save_timer:is_closing() then
    save_timer:stop()
  end
  if vim.bo.buftype == "" and vim.bo.modified then
    vim.cmd "silent! noautocmd write"
  end
end
local function save_soon()
  if not save_timer or save_timer:is_closing() then
    return
  end
  save_timer:stop()
  save_timer:start(200, 0, vim.schedule_wrap(save))
end
vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI", "TextChangedP" }, { callback = save_soon })
vim.api.nvim_create_autocmd({ "InsertLeave", "FocusLost" }, { callback = save })
vim.api.nvim_create_autocmd("FocusGained", {
  callback = function()
    if vim.fn.getcmdwintype() == "" then
      vim.cmd "silent! checktime"
    end
  end,
})
vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = function()
    save()
    if save_timer and not save_timer:is_closing() then
      save_timer:stop()
      save_timer:close()
    end
  end,
})

-- Highlighting with the mouse copies when you let go, as in a shell, and the highlight
-- stays, so Delete then removes it.
vim.keymap.set("x", "<LeftRelease>", function()
  local mode = vim.fn.mode()
  local lines = vim.fn.getregion(vim.fn.getpos "v", vim.fn.getpos ".", { type = mode })
  vim.schedule(function()
    vim.fn.setreg("+", lines, mode)
  end)
  return "<LeftRelease>"
end, { expr = true, desc = "Copy what's highlighted" })
for _, key in ipairs { "<BS>", "<Del>" } do
  vim.keymap.set("x", key, '"_d', { desc = "Delete what's highlighted" }) -- what you copied stays copied
end

keys.map("i", "exit_insert", "<Esc>", {}, "jk")

-- Back to the tab's own pane, also while typing.
local function go(flag)
  return function()
    vim.system { "tmux", "select-pane", "-t", pane, flag }
  end
end
if pane then
  keys.map({ "n", "i", "x" }, "pane_left", go "-L", {}, "Ctrl-h")
  keys.map("n", "pane_down", go "-D", {}, "Ctrl-j")
  keys.map("n", "pane_up", go "-U", {}, "Ctrl-k")
  keys.map("n", "pane_right", go "-R", {}, "Ctrl-l")
end

function _G.agvim_close_notes()
  save()
  vim.cmd "qa!"
end
o.winbar = "  Notes%=%@v:lua.agvim_close_notes@ 󰅖 %X"

-- At the end, ready to type.
vim.api.nvim_create_autocmd("VimEnter", {
  callback = function()
    vim.cmd "normal! G"
    vim.cmd "startinsert!"
  end,
})
