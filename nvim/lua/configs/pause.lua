-- lib/pause pauses this Neovim, and all it started, while its tab is out of sight.
-- This tells its tmux pane how to reach it (@nvim-server), and answers whether
-- pausing now would stop something that should go on.
local M = {}

-- 1 while something here is working by itself or for someone else: a terminal with a
-- program running in it (Claude on Space ac, a :terminal), a Claude connected to this
-- Neovim from a tab of its own (Space tc, /ide), which asks it for diagnostics and
-- shows its edits here, a debug session (:FlutterRun is one), or an install by Mason
-- or lazy. A number, as lib/pause reads the answer as text.
function M.busy()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buftype == "terminal" then
      local job = vim.b[buf].terminal_job_id
      if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
        return 1
      end
    end
  end
  -- Only what's loaded already: asking mustn't load a plugin.
  local claude = package.loaded["claudecode"]
  if claude and claude.is_claude_connected then
    local ok, connected = pcall(claude.is_claude_connected)
    if ok and connected then
      return 1
    end
  end
  local dap = package.loaded["dap"]
  if dap and dap.session() then
    return 1
  end
  local registry = package.loaded["mason-registry"]
  if registry then
    local ok, installing = pcall(function()
      for _, pkg in ipairs(registry.get_all_packages()) do
        if pkg:is_installing() then
          return true
        end
      end
    end)
    if ok and installing then
      return 1
    end
  end
  local process = package.loaded["lazy.manage.process"]
  if process and type(process.running) == "table" then
    -- It forgets an ended one only when its memory is collected, so each is asked.
    local ok, running = pcall(function()
      for handle in pairs(process.running) do
        if not handle:is_closing() then
          return true
        end
      end
    end)
    if ok and running then
      return 1
    end
  end
  local livepreview = package.loaded["livepreview"]
  if livepreview and livepreview.is_running then
    local ok, running = pcall(livepreview.is_running)
    if ok and running then
      return 1
    end
  end
  return 0
end

local pane = vim.env.TMUX_PANE
if pane and vim.env.TMUX and not vim.env.NVIM and not vim.g.diff_only then
  local function tell()
    if #vim.api.nvim_list_uis() == 0 then
      return
    end
    if vim.v.servername ~= "" then
      vim.system { "tmux", "set-option", "-p", "-t", pane, "@nvim-server", vim.v.servername }
    end
  end
  -- Also after :restart (agvim refresh): the new Neovim has a new address.
  vim.api.nvim_create_autocmd("VimEnter", {
    group = vim.api.nvim_create_augroup("AgvimPause", { clear = true }),
    callback = tell,
  })
  if vim.v.vim_did_enter == 1 then
    tell()
  end
end

return M
