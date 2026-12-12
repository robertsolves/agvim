require "nvchad.mappings"

local keys = require "configs.keys"
local map = vim.keymap.set
local kmap = keys.map
local opts = { noremap = true, silent = true }

local function with_desc(desc)
  return vim.tbl_extend("force", opts, { desc = desc })
end

-- Restore vim-tmux-navigator over NvChad's default <C-h/j/k/l> window mappings.
kmap("n", "pane_left", "<cmd>TmuxNavigateLeft<cr>", with_desc "Window left", "Ctrl-h")
kmap("n", "pane_down", "<cmd>TmuxNavigateDown<cr>", with_desc "Window down", "Ctrl-j")
kmap("n", "pane_up", "<cmd>TmuxNavigateUp<cr>", with_desc "Window up", "Ctrl-k")
kmap("n", "pane_right", "<cmd>TmuxNavigateRight<cr>", with_desc "Window right", "Ctrl-l")

--------------------------------------------------------------------------------
-- General Mappings
--------------------------------------------------------------------------------

-- Space c-, not under Space /: that toggles a comment, and would wait for more keys.
kmap("n", "comment_separator", function()
  require("configs.add_comment_separator").add_comment_separator()
end, with_desc "Insert comment separator", "<Leader>c-")

-- Exit terminal mode.
kmap("t", "exit_terminal", "<C-\\><C-N>", opts, "Ctrl-w")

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

-- Exit insert mode (jk by default; configure in keys.conf).
kmap("i", "exit_insert", "<Esc>", opts, "jk")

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
kmap("n", "diag_line", function()
  vim.diagnostic.open_float { scope = "line" }
end, with_desc "Line diagnostics", "<Leader>qt")

-- Toggle inline error text.
kmap("n", "diag_toggle", function()
  local on = not vim.diagnostic.config().virtual_text
  vim.diagnostic.config { virtual_text = on }
end, with_desc "Toggle inline diagnostics", "<Leader>qv")

-- The error's message where it jumped to (opts.float goes in Neovim 0.14).
local function error_float(_, bufnr)
  vim.diagnostic.open_float { bufnr = bufnr, scope = "cursor" }
end
kmap("n", "diag_next_error", function()
  vim.diagnostic.jump { count = 1, severity = vim.diagnostic.severity.ERROR, on_jump = error_float }
end, with_desc "Next error", "]e")
kmap("n", "diag_prev_error", function()
  vim.diagnostic.jump { count = -1, severity = vim.diagnostic.severity.ERROR, on_jump = error_float }
end, with_desc "Previous error", "[e")

--------------------------------------------------------------------------------
-- LSP Mappings (Neovim also maps K hover, grn rename, gra actions, grr refs)
--------------------------------------------------------------------------------

-- Refactor a symbol.
kmap({ "n", "v" }, "lsp_rename", vim.lsp.buf.rename, with_desc "Refactor a symbol", "<Leader>rs")

-- Search and replace across the project with regex.
kmap({ "n", "v" }, "search_replace", "<cmd>GrugFar<CR>", with_desc "Replace text using regex", "<Leader>rr")

-- Code actions (quick fixes, imports, wrap widget, etc.).
kmap({ "n", "v" }, "lsp_code_action", vim.lsp.buf.code_action, with_desc "Code action", "<Leader>ca")

-- Show hover information.
kmap("n", "lsp_hover", vim.lsp.buf.hover, with_desc "Show hover information", "<Leader>I")

-- Go to the definition of a symbol.
kmap("n", "lsp_definition", vim.lsp.buf.definition, with_desc "Go to the definition", "<Leader>gd")

-- Find references to a symbol.
kmap("n", "lsp_references", "<cmd>Telescope lsp_references<CR>", with_desc "Find references", "<Leader>gr")

-- Go to implementations.
kmap("n", "lsp_implementations", "<cmd>Telescope lsp_implementations<CR>", with_desc "Find implementations", "<Leader>gi")

-- Search symbols in the workspace.
kmap("n", "lsp_symbols", "<cmd>Telescope lsp_dynamic_workspace_symbols<CR>", with_desc "Find workspace symbols", "<Leader>fs")

-- Toggle inlay hints (types, parameter names).
kmap("n", "lsp_inlay_hints", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled())
end, with_desc "Toggle inlay hints", "<Leader>ih")

--------------------------------------------------------------------------------
-- NVIM DAP Mappings (all DAP keys are configured in keys.conf and plugins/debug.lua)
--------------------------------------------------------------------------------

local function dap(fn)
  return function()
    require("dap")[fn]()
  end
end

kmap("n", "dap_step_into", dap "step_into", with_desc "Step into", "<Leader>dl")
kmap("n", "dap_step_over", dap "step_over", with_desc "Step over", "<Leader>dj")
kmap("n", "dap_step_out", dap "step_out", with_desc "Step out", "<Leader>dk")
kmap("n", "dap_continue", dap "continue", with_desc "Continue", "<Leader>dc")
kmap("n", "dap_breakpoint", dap "toggle_breakpoint", with_desc "Toggle breakpoint", "<Leader>db")
kmap("n", "dap_breakpoint_cond", function()
  local cond = vim.fn.input "Breakpoint condition: "
  if cond ~= "" then
    require("dap").set_breakpoint(cond)
  end
end, with_desc "Set conditional breakpoint", "<Leader>dd")
kmap("n", "dap_terminate", dap "terminate", with_desc "Terminate debugger", "<Leader>de")
kmap("n", "dap_run_last", dap "run_last", with_desc "Run last session", "<Leader>dr")
kmap("n", "dap_ui", function()
  require "dap"
  require("dapui").toggle()
end, with_desc "Toggle debugger UI", "<Leader>du")
kmap({ "n", "v" }, "dap_eval", function()
  require "dap"
  require("dapui").eval()
end, with_desc "Evaluate expression", "<Leader>dh")

--------------------------------------------------------------------------------
-- Git Mappings
--------------------------------------------------------------------------------

kmap("n", "git_preview_hunk", "<cmd>Gitsigns preview_hunk<CR>", with_desc "Preview hunk", "<Leader>gh")
kmap("n", "git_blame_line", "<cmd>Gitsigns blame_line<CR>", with_desc "Blame line", "<Leader>gb")
kmap("n", "git_next_hunk", "<cmd>Gitsigns next_hunk<CR>", with_desc "Next hunk", "]h")
kmap("n", "git_prev_hunk", "<cmd>Gitsigns prev_hunk<CR>", with_desc "Previous hunk", "[h")
kmap("n", "git_stage_hunk", "<cmd>Gitsigns stage_hunk<CR>", with_desc "Stage hunk", "<Leader>gs")
kmap("n", "git_reset_hunk", "<cmd>Gitsigns reset_hunk<CR>", with_desc "Undo hunk (discard change)", "<Leader>gu")
kmap("n", "git_word_diff", "<cmd>Gitsigns toggle_word_diff<CR>", with_desc "Toggle word-level diff", "<Leader>gw")

-- lazygit in a floating terminal. TCELL_NEGOTIATE=disable avoids tcell/v3's
-- capability probes stalling or mis-rendering inside nested tmux + libvterm.
kmap("n", "git_lazygit", function()
  require("nvchad.term").toggle { pos = "float", id = "lazygit", cmd = "TCELL_NEGOTIATE=disable lazygit" }
end, with_desc "lazygit", "<Leader>gg")

--------------------------------------------------------------------------------
-- Shell and agent tabs (configs/terminals.lua): full-screen tmux tabs along the
-- bottom. Workspace keys live in keys.conf.
--------------------------------------------------------------------------------

local terminals = require "configs.terminals"
local function term(fn, ...)
  local args = { ... }
  return function()
    terminals[fn](unpack(args))
  end
end

-- New shell tab, rename the current tab.
kmap("n", "term_new", term "new", with_desc "Terminal: new shell tab", "<Leader>tn")
kmap("n", "term_rename", term "rename", with_desc "Terminal: rename tab", "<Leader>tr")

-- Send to the agent tab you used last (any agent): the selection, the change or
-- line under the cursor, or the errors here. It lands in the prompt, unsent.
kmap({ "n", "x" }, "agent_send", term "send_selection", with_desc "Agent: send selection / change / line", "<Leader>a>")
kmap("n", "agent_send_errors", term "send_diagnostics", with_desc "Agent: send errors here", "<Leader>ae")
kmap("n", "agent_resume", term "resume_session", with_desc "Agent: /resume-session", "<Leader>tR")
kmap("n", "agent_skills", term "skills", with_desc "Agent: add skills and commands", "<Leader>tS")

-- Agents: <leader>t + key opens a new one as a tab.
for _, agent in ipairs(terminals.agents) do
  map("n", "<Leader>t" .. agent.key, term("new", agent.name, agent.cmd), with_desc("New " .. agent.name))
end
