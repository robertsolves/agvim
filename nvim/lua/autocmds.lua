require "nvchad.autocmds"

local autocmd = vim.api.nvim_create_autocmd

-- nvim-treesitter's main branch only installs parsers; Neovim itself highlights,
-- so start it for every normal-sized buffer that has a parser.
autocmd("FileType", {
  callback = function(args)
    local name = vim.api.nvim_buf_get_name(args.buf)
    if name ~= "" then
      local stat = vim.uv.fs_stat(name)
      if stat and stat.size > 512 * 1024 then
        return
      end
    end
    -- Compound filetypes like "yaml.docker-compose" use the first part's parser.
    local ft = vim.bo[args.buf].filetype:match "^[^.]+"
    local lang = ft and vim.treesitter.language.get_lang(ft)
    if lang and pcall(vim.treesitter.start, args.buf, lang) and vim.bo[args.buf].buftype == "" then
      for _, win in ipairs(vim.fn.win_findbuf(args.buf)) do
        if vim.api.nvim_win_get_config(win).relative == "" then
          vim.wo[win][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
          vim.wo[win][0].foldmethod = "expr"
          vim.wo[win][0].foldlevel = 99
        end
      end
    end
  end,
})

-- Briefly flash yanked text.
autocmd("TextYankPost", {
  callback = function()
    vim.hl.on_yank { timeout = 150 }
  end,
})

-- Agents in the other tabs edit files on disk; reload them in the code windows.
-- Unchanged buffers reload silently; a buffer with unsaved edits asks.
-- Uses fs_event on parent directories of visible buffers (zero idle CPU).
vim.o.autoread = true
autocmd({ "FocusGained", "BufEnter", "CursorHold", "TermLeave", "TermClose" }, {
  callback = function()
    if vim.fn.getcmdwintype() == "" then
      vim.cmd "checktime"
    end
  end,
})
if not vim.g.diff_only and #vim.api.nvim_list_uis() > 0 then
  local dir_watchers = {} -- dir -> { handle = uv_fs_event, files = { [basename] = true } }
  local check_timer = vim.uv.new_timer()
  local function schedule_checktime()
    if not check_timer or check_timer:is_closing() then
      return
    end
    check_timer:stop()
    check_timer:start(
      150,
      0,
      vim.schedule_wrap(function()
        if vim.api.nvim_get_mode().mode ~= "c" and vim.fn.getcmdwintype() == "" then
          vim.cmd "silent! checktime"
        end
      end)
    )
  end
  local function stop_watcher(dir)
    local entry = dir_watchers[dir]
    if not entry then
      return
    end
    dir_watchers[dir] = nil
    if entry.handle and not entry.handle:is_closing() then
      entry.handle:stop()
      entry.handle:close()
    end
  end
  local function sync_watchers()
    local wanted = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local buf = vim.api.nvim_win_get_buf(win)
      if vim.bo[buf].buftype == "" then
        local name = vim.api.nvim_buf_get_name(buf)
        if name ~= "" then
          local dir = vim.fs.dirname(name)
          local base = vim.fs.basename(name)
          if dir and base and base ~= "" then
            wanted[dir] = wanted[dir] or {}
            wanted[dir][base] = true
          end
        end
      end
    end
    for dir in pairs(dir_watchers) do
      if not wanted[dir] then
        stop_watcher(dir)
      end
    end
    for dir, files in pairs(wanted) do
      if dir_watchers[dir] then
        dir_watchers[dir].files = files
      else
        local handle = vim.uv.new_fs_event()
        if handle then
          local entry = { handle = handle, files = files }
          local ok = handle:start(dir, {}, function(err, filename)
            if err then
              return
            end
            if not filename or entry.files[filename] then
              schedule_checktime()
            end
          end)
          if ok then
            dir_watchers[dir] = entry
          elseif not handle:is_closing() then
            handle:close()
          end
        end
      end
    end
  end
  local watch_group = vim.api.nvim_create_augroup("AgvimChecktimeWatch", { clear = true })
  autocmd({ "BufWinEnter", "BufWinLeave", "BufWritePost" }, {
    group = watch_group,
    callback = vim.schedule_wrap(sync_watchers),
  })
  autocmd("VimLeavePre", {
    group = watch_group,
    callback = function()
      for dir in pairs(dir_watchers) do
        stop_watcher(dir)
      end
      if check_timer and not check_timer:is_closing() then
        check_timer:stop()
        check_timer:close()
      end
    end,
  })
end

-- Clicking or moving into a live terminal (agent or shell) starts typing straight away.
autocmd("BufEnter", {
  pattern = "term://*",
  callback = function()
    local job = vim.b.terminal_job_id
    if job and vim.fn.jobwait({ job }, 0)[1] == -1 then
      vim.cmd "startinsert"
    end
  end,
})

-- Open files, splits and cursors come back when the project reopens.
require "configs.session"
-- :AgvimRefresh, which agvim refresh sends to each running Neovim.
require "configs.refresh"
-- The tabs' colours follow the theme.
require "configs.tab_colours"
-- Out of sight, this Neovim is paused (lib/pause): how to reach it, and when not to.
require "configs.pause"

-- Logs (lsp.log, mason.log...) grow for as long as you use Neovim: one over 5 MB is
-- emptied a few seconds after starting, so they never fill the disk.
vim.defer_fn(function()
  for _, file in ipairs(vim.fn.glob(vim.fn.stdpath "log" .. "/*.log", false, true)) do
    local stat = vim.uv.fs_stat(file)
    if stat and stat.size > 5 * 1024 * 1024 then
      local f = io.open(file, "w")
      if f then
        f:close()
      end
    end
  end
end, 5000)
