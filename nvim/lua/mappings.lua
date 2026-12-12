require "nvchad.mappings"

local map = vim.keymap.set
local opts = { noremap = true, silent = true }

local function with_desc(desc)
  return vim.tbl_extend("force", opts, { desc = desc })
end

-- Restore vim-tmux-navigator over NvChad's default <C-h/j/k/l> window mappings.
map("n", "<C-h>", "<cmd>TmuxNavigateLeft<cr>", with_desc "Window left")
map("n", "<C-j>", "<cmd>TmuxNavigateDown<cr>", with_desc "Window down")
map("n", "<C-k>", "<cmd>TmuxNavigateUp<cr>", with_desc "Window up")
map("n", "<C-l>", "<cmd>TmuxNavigateRight<cr>", with_desc "Window right")

--------------------------------------------------------------------------------
-- General Mappings
--------------------------------------------------------------------------------

-- Space c-, not under Space /: that toggles a comment, and would wait for more keys.
map("n", "<Leader>c-", function()
  require("configs.add_comment_separator").add_comment_separator()
end, with_desc "Insert comment separator")

-- Exit terminal mode using 'C-w'.
map("t", "<C-w>", "<C-\\><C-N>", opts)

-- Tab twice quickly: the next window (what Ctrl-w w does). One Tab waits a moment
-- for the second, then does what it did before: the next buffer.
local double_tab_ms = 250
local last_tab = 0
local tab_seq = 0
local single_tab

map("n", "<Tab>", function()
  local now = (vim.uv or vim.loop).hrtime() / 1e6
  if now - last_tab <= double_tab_ms then
    last_tab = 0
    tab_seq = tab_seq + 1
    if single_tab and not single_tab:is_closing() then
      single_tab:stop()
      single_tab:close()
    end
    single_tab = nil
    vim.cmd "wincmd w"
  else
    last_tab = now
    tab_seq = tab_seq + 1
    local seq = tab_seq
    if single_tab and not single_tab:is_closing() then
      single_tab:stop()
      single_tab:close()
    end
    single_tab = vim.defer_fn(function()
      if tab_seq ~= seq then
        return
      end
      single_tab = nil
      last_tab = 0
      require("nvchad.tabufline").next()
    end, double_tab_ms)
  end
end, with_desc "Next buffer, or Tab twice quickly for the next window")

-- Exit insert mode using 'jk'.
map("i", "jk", "<Esc>", opts)

-- F13-F16: Normal, Insert, Visual and Command mode, from any mode. Leaving: <Esc>,
-- but a mapped <Esc> runs a half-typed command (:help c_<Esc>), so <C-c> there,
-- and a terminal would get the <Esc> itself, so <C-\><C-N> there.
for key, after in pairs { F13 = "", F14 = "i", F15 = "v", F16 = '<Cmd>call feedkeys(":")<CR>' } do
  map({ "i", "n", "v" }, "<" .. key .. ">", "<Esc>" .. after, opts)
  map("c", "<" .. key .. ">", "<C-c>" .. after, opts)
  map("t", "<" .. key .. ">", "<C-\\><C-N>" .. after, opts)
end

-- F19: Exit Terminal mode.
map("t", "<F19>", "exit<CR>", opts)

-- F19: Write out current buffer (while in insert mode).
map("i", "<F19>", "<Esc>:w<CR>a", opts)

--------------------------------------------------------------------------------
-- Diagnostics
--------------------------------------------------------------------------------

-- Show the full message for the current line.
-- Problems are under Space q: Space x closes the buffer (NvChad), and keys under it
-- would make it wait.
map("n", "<Leader>qt", function()
  vim.diagnostic.open_float { scope = "line" }
end, with_desc "Line diagnostics")

-- Toggle inline error text.
map("n", "<Leader>qv", function()
  local on = not vim.diagnostic.config().virtual_text
  vim.diagnostic.config { virtual_text = on }
end, with_desc "Toggle inline diagnostics")

-- The error's message where it jumped to (opts.float goes in Neovim 0.14).
local function error_float(_, bufnr)
  vim.diagnostic.open_float { bufnr = bufnr, scope = "cursor" }
end
map("n", "]e", function()
  vim.diagnostic.jump { count = 1, severity = vim.diagnostic.severity.ERROR, on_jump = error_float }
end, with_desc "Next error")
map("n", "[e", function()
  vim.diagnostic.jump { count = -1, severity = vim.diagnostic.severity.ERROR, on_jump = error_float }
end, with_desc "Previous error")

--------------------------------------------------------------------------------
-- LSP Mappings (Neovim also maps K hover, grn rename, gra actions, grr refs)
--------------------------------------------------------------------------------

-- Refactor a symbol.
map({ "n", "v" }, "<Leader>rs", vim.lsp.buf.rename, with_desc "Refactor a symbol")

-- Search and replace across the project with regex.
map({ "n", "v" }, "<Leader>rr", "<cmd>GrugFar<CR>", with_desc "Replace text using regex")

-- Code actions (quick fixes, imports, wrap widget, etc.).
map({ "n", "v" }, "<Leader>ca", vim.lsp.buf.code_action, with_desc "Code action")

-- Show hover information.
map("n", "<Leader>I", vim.lsp.buf.hover, with_desc "Show hover information")

-- Go to the definition of a symbol.
map("n", "<Leader>gd", vim.lsp.buf.definition, with_desc "Go to the definition")

-- Find references to a symbol.
map("n", "<Leader>gr", "<cmd>Telescope lsp_references<CR>", with_desc "Find references")

-- Go to implementations.
map("n", "<Leader>gi", "<cmd>Telescope lsp_implementations<CR>", with_desc "Find implementations")

-- Search symbols in the workspace.
map("n", "<Leader>fs", "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>", with_desc "Find workspace symbols")

-- Toggle inlay hints (types, parameter names).
map("n", "<Leader>ih", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, with_desc "Toggle inlay hints")

--------------------------------------------------------------------------------
-- NVIM DAP Mappings (F5/F9/F10/F11 are in plugins/debug.lua)
--------------------------------------------------------------------------------

local function dap(fn)
  return function()
    require("dap")[fn]()
  end
end

map("n", "<Leader>dl", dap "step_into", with_desc "Step into")
map("n", "<Leader>dj", dap "step_over", with_desc "Step over")
map("n", "<Leader>dk", dap "step_out", with_desc "Step out")
map("n", "<Leader>dc", dap "continue", with_desc "Continue")
map("n", "<Leader>db", dap "toggle_breakpoint", with_desc "Toggle breakpoint")
map("n", "<Leader>dd", function()
  local cond = vim.fn.input "Breakpoint condition: "
  if cond ~= "" then
    require("dap").set_breakpoint(cond)
  end
end, with_desc "Set conditional breakpoint")
map("n", "<Leader>de", dap "terminate", with_desc "Terminate debugger")
map("n", "<Leader>dr", dap "run_last", with_desc "Run last session")
map("n", "<Leader>du", function()
  require "dap"
  require("dapui").toggle()
end, with_desc "Toggle debugger UI")
map({ "n", "v" }, "<Leader>dh", function()
  require "dap"
  require("dapui").eval()
end, with_desc "Evaluate expression")

--------------------------------------------------------------------------------
-- Git Mappings
--------------------------------------------------------------------------------

map("n", "<Leader>gh", "<cmd>Gitsigns preview_hunk<CR>", with_desc "Preview hunk")
map("n", "<Leader>gb", "<cmd>Gitsigns blame_line<CR>", with_desc "Blame line")
map("n", "]h", "<cmd>Gitsigns next_hunk<CR>", with_desc "Next hunk")
map("n", "[h", "<cmd>Gitsigns prev_hunk<CR>", with_desc "Previous hunk")
map("n", "<Leader>gs", "<cmd>Gitsigns stage_hunk<CR>", with_desc "Stage hunk")
map("n", "<Leader>gu", "<cmd>Gitsigns reset_hunk<CR>", with_desc "Undo hunk (discard change)")
map("n", "<Leader>gw", "<cmd>Gitsigns toggle_word_diff<CR>", with_desc "Toggle word-level diff")

-- lazygit in a floating terminal. TCELL_NEGOTIATE=disable avoids tcell/v3's
-- capability probes stalling or mis-rendering inside nested tmux + libvterm.
map("n", "<Leader>gg", function()
  require("nvchad.term").toggle { pos = "float", id = "lazygit", cmd = "TCELL_NEGOTIATE=disable lazygit" }
end, with_desc "lazygit")

--------------------------------------------------------------------------------
-- Shell and agent tabs (configs/terminals.lua): full-screen tmux tabs along the
-- bottom. Alt-t, Alt-. / Alt-, are tmux keys (tmux.conf).
--------------------------------------------------------------------------------

local terminals = require "configs.terminals"
local function term(fn, ...)
  local args = { ... }
  return function()
    terminals[fn](unpack(args))
  end
end

-- New shell tab, rename the current tab.
map("n", "<Leader>tn", term "new", with_desc "Terminal: new shell tab")
map("n", "<Leader>tr", term "rename", with_desc "Terminal: rename tab")

-- Send to the agent tab you used last (any agent): the selection, the change or
-- line under the cursor, or the errors here. It lands in the prompt, unsent.
map({ "n", "x" }, "<Leader>a>", term "send_selection", with_desc "Agent: send selection / change / line")
map("n", "<Leader>ae", term "send_diagnostics", with_desc "Agent: send errors here")
map("n", "<Leader>tR", term "resume_session", with_desc "Agent: /resume-session")
map("n", "<Leader>tS", term "skills", with_desc "Agent: add skills and commands")

-- Agents: <leader>t + key opens a new one as a tab.
for _, agent in ipairs(terminals.agents) do
  map("n", "<Leader>t" .. agent.key, term("new", agent.name, agent.cmd), with_desc("New " .. agent.name))
end
