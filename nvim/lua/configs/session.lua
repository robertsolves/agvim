-- Keeps this Neovim's open files, splits and cursors in a session file for its
-- tmux pane, so a project that's closed or lost in a crash reopens Neovim as it
-- was (lib/project save copies the file, restore opens it with nvim -S).
local pane = vim.env.TMUX_PANE
-- Every tmux server numbers its panes from %0, so the file is also kept per server
-- (its socket and pid, as lib/project finds it): a test's Neovim, or one left from a
-- server that's gone, can't write over yours.
local socket, pid = (vim.env.TMUX or ""):match "^(.-),(%d+),"
if not pane or not socket or vim.env.NVIM or vim.g.diff_only or #vim.api.nvim_list_uis() == 0 then
  return
end

local root_dir = vim.fn.stdpath "state" .. "/agvim-sessions"
local dir = root_dir .. "/" .. socket:gsub("[^%w]", "_") .. "-" .. pid
local file = dir .. "/" .. pane:gsub("%%", "") .. ".vim"
vim.fn.mkdir(dir, "p")

-- Remove stale session folders left by dead tmux servers.
vim.schedule(function()
  for name, kind in vim.fs.dir(root_dir) do
    if kind == "directory" then
      local spid = tonumber(name:match "-(%d+)$")
      if spid and spid ~= tonumber(pid) then
        local alive, err = vim.uv.kill(spid, 0)
        if alive == nil and err == "ESRCH" then
          pcall(vim.fn.delete, root_dir .. "/" .. name, "rf")
        end
      end
    end
  end
end)

local function write()
  if vim.fn.getcmdwintype() ~= "" or #vim.api.nvim_list_uis() == 0 then
    return
  end
  local old = vim.o.sessionoptions
  vim.opt.sessionoptions:remove { "terminal", "blank" }
  pcall(vim.cmd, "silent mksession! " .. vim.fn.fnameescape(file))
  vim.o.sessionoptions = old
end

-- A few seconds after things settle, not on every keystroke.
local timer = vim.uv.new_timer()
local function soon()
  if not timer or timer:is_closing() then
    return
  end
  timer:stop()
  timer:start(3000, 0, vim.schedule_wrap(write))
end

local group = vim.api.nvim_create_augroup("AgvimSession", { clear = true })
vim.api.nvim_create_autocmd(
  { "BufLeave", "FocusLost", "BufDelete", "WinNew", "WinClosed", "TabNew", "TabClosed", "DirChanged" },
  { group = group, callback = soon }
)
vim.api.nvim_create_autocmd("SessionLoadPost", {
  group = group,
  callback = function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_valid(buf) then
        local name = vim.api.nvim_buf_get_name(buf)
        if name:match "NvimTree_%d+$" and vim.bo[buf].filetype ~= "NvimTree" then
          pcall(vim.api.nvim_buf_delete, buf, { force = true })
        end
      end
    end
  end,
})
vim.api.nvim_create_autocmd("VimLeavePre", {
  group = group,
  callback = function()
    if timer and not timer:is_closing() then
      timer:stop()
      timer:close()
    end
    write()
  end,
})
