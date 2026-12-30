-- agvim refresh restarts each running Neovim with the same files and splits
-- (lib/project). A terminal inside Neovim (Claude on Space ac, a :terminal) would
-- end with the restart, so a Neovim with one running is left alone and says why.
local M = {}

local function running_terminals()
  local n = 0
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buftype == "terminal" then
      local job = vim.b[buf].terminal_job_id
      if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
        n = n + 1
      end
    end
  end
  return n
end

function M.restart(file)
  if running_terminals() > 0 then
    vim.notify(
      "agvim refresh: not restarted, a terminal is running in this Neovim. :restart when it's done.",
      vim.log.levels.WARN
    )
    return
  end
  vim.cmd "silent! wall"
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified then
      vim.notify(
        "agvim refresh: not restarted, unsaved buffer remains (" .. vim.fn.bufname(buf) .. "). Save or close it first.",
        vim.log.levels.WARN
      )
      return
    end
  end
  pcall(function()
    if package.loaded["nvim-tree.api"] then
      require("nvim-tree.api").tree.close()
    end
  end)
  local old = vim.o.sessionoptions
  vim.opt.sessionoptions:remove { "terminal", "blank" }
  vim.cmd("mksession! " .. vim.fn.fnameescape(file))
  vim.o.sessionoptions = old
  -- "!": :restart would save and restore a session of its own too (:help :restart).
  vim.cmd("restart! source " .. vim.fn.fnameescape(file))
end

vim.api.nvim_create_user_command("AgvimRefresh", function(opts)
  M.restart(opts.args)
end, { nargs = 1, complete = "file", desc = "agvim refresh: restart with the same files and splits" })

-- On :restart (including agvim refresh), the TUI starts the new server before the old
-- one finishes tearing down child jobs (LSPs, Copilot) and deleting its swapfiles.
-- Releasing swapfiles in VimLeave — once exit is committed, before job teardown —
-- stops the new server from hitting W325 and leaving .swo files behind.
local group = vim.api.nvim_create_augroup("AgvimRefreshSwap", { clear = true })
vim.api.nvim_create_autocmd("VimLeave", {
  group = group,
  callback = function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].swapfile then
        pcall(function()
          vim.bo[buf].swapfile = false
        end)
      end
    end
  end,
})

return M
