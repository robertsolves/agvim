-- NvimTree with custom keymaps
local agvim_keys = require "configs.keys"
local function nvim_tree_on_attach(bufnr)
  local api = require "nvim-tree.api"
  local function opts(desc)
    return { desc = "nvim-tree: " .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
  end

  -- Default mappings from nvim-tree
  api.config.mappings.default_on_attach(bufnr)
  -- Custom mappings
  vim.keymap.set("n", "?", api.tree.toggle_help, opts "Help")
  vim.keymap.set("n", "\\", api.tree.change_root_to_parent, opts "Up")
  vim.keymap.set("n", "<C-CR>", function()
    local node = api.tree.get_node_under_cursor()
    if node and node.nodes then
      api.tree.change_root_to_node(node)
    end
  end, opts "Down")
end

return {
  {
    -- Kept in this repo (local-plugins/) with fixes the GitHub version lacks.
    "dev-cetera/nvim-color-line-numbers-by-mode",
    dir = vim.fn.stdpath "config" .. "/local-plugins/nvim-color-line-numbers-by-mode",
    event = "UIEnter",
    opts = {},
  },

  {
    "nvim-tree/nvim-tree.lua",
    -- Open the tree on start, then put the cursor back in the file you opened.
    init = function()
      vim.api.nvim_create_autocmd("VimEnter", {
        callback = function(data)
          if vim.g.diff_only or #vim.api.nvim_list_uis() == 0 then
            return
          end
          local api = require "nvim-tree.api"
          if api.tree.is_visible() then
            return
          end
          local opened_file = vim.fn.filereadable(data.file) == 1
          api.tree.open()
          if opened_file then
            vim.cmd.wincmd "p"
          end
        end,
      })
    end,
    config = function(_, opts)
      require("nvim-tree").setup(opts)
      local reload_timer = vim.uv.new_timer()
      local function reload_tree()
        if not reload_timer or reload_timer:is_closing() then
          return
        end
        reload_timer:stop()
        reload_timer:start(
          250,
          0,
          vim.schedule_wrap(function()
            if vim.api.nvim_get_mode().mode ~= "n" or vim.fn.getcmdwintype() ~= "" then
              return
            end
            local api = require "nvim-tree.api"
            if api.tree.is_visible() then
              pcall(api.tree.reload)
            end
          end)
        )
      end

      -- Refresh the tree when returning to Neovim or when git HEAD/index changes
      -- (agents, shells, lazygit), using fs_event with zero idle CPU.
      local group = vim.api.nvim_create_augroup("AgvimNvimTreeRefresh", { clear = true })
      vim.api.nvim_create_autocmd(
        { "FocusGained", "FileChangedShellPost", "ShellCmdPost", "TermLeave", "TermClose" },
        { group = group, callback = reload_tree }
      )
      local git_watcher
      local function stop_git_watcher()
        if git_watcher and not git_watcher:is_closing() then
          git_watcher:stop()
          git_watcher:close()
        end
        git_watcher = nil
      end
      local function git_dir_for(cwd)
        local dotgit = cwd .. "/.git"
        local st = vim.uv.fs_stat(dotgit)
        if not st then
          return nil
        end
        if st.type == "directory" then
          return dotgit
        end
        if st.type == "file" then
          local f = io.open(dotgit, "r")
          if f then
            local line = f:read "*l"
            f:close()
            local dir = line and line:match "^gitdir:%s*(.+)$"
            if dir then
              return dir:sub(1, 1) == "/" and dir or (cwd .. "/" .. dir)
            end
          end
        end
      end
      local function watch_git()
        stop_git_watcher()
        local gd = git_dir_for(vim.fn.getcwd())
        if not gd then
          return
        end
        local handle = vim.uv.new_fs_event()
        if not handle then
          return
        end
        local ok = handle:start(gd, {}, function(err, filename)
          if err then
            return
          end
          if filename == "HEAD" or filename == "index" then
            reload_tree()
          end
        end)
        if ok then
          git_watcher = handle
        elseif not handle:is_closing() then
          handle:close()
        end
      end
      watch_git()
      vim.api.nvim_create_autocmd("DirChanged", {
        group = group,
        callback = function()
          watch_git()
          reload_tree()
        end,
      })
      vim.api.nvim_create_autocmd("VimLeavePre", {
        group = group,
        callback = function()
          stop_git_watcher()
          if reload_timer and not reload_timer:is_closing() then
            reload_timer:stop()
            reload_timer:close()
          end
        end,
      })
    end,
    opts = function()
      local opts = require "nvchad.configs.nvimtree"
      opts.view = vim.tbl_extend("force", opts.view or {}, { width = 60 })
      opts.on_attach = nvim_tree_on_attach
      -- Big repos need more than the default 400ms for git status.
      opts.git = vim.tbl_extend("force", opts.git or {}, { timeout = 3000 })
      -- Show git-ignored files (greyed out) instead of hiding them; `I` still toggles.
      opts.filters = vim.tbl_extend("force", opts.filters or {}, { git_ignored = false })
      -- Keep filesystem watchers responsive by ignoring noisy VCS/build folders.
      opts.filesystem_watchers = vim.tbl_extend("force", opts.filesystem_watchers or {}, {
        enable = true,
        debounce_delay = 100,
        ignore_dirs = {
          "/\\.git$",
          "/node_modules$",
          "/\\.dart_tool$",
          "/build$",
          "/\\.build$",
          "/target$",
          "/\\.venv$",
          "/\\.terraform$",
          "/Pods$",
          "/\\.gradle$",
          "/__pycache__$",
          "/\\.next$",
          "/dist$",
        },
      })
      return opts
    end,
  },

  {
    "okuuva/auto-save.nvim",
    version = "^1",
    cmd = "ASToggle",
    event = { "InsertLeave", "TextChanged", "BufLeave", "FocusLost" },
    -- Mark auto-saves so conform skips format-on-save for them.
    init = function()
      vim.api.nvim_create_autocmd("User", {
        pattern = "AutoSaveWritePre",
        callback = function(args)
          if args.data and args.data.saved_buffer then
            vim.b[args.data.saved_buffer].autosaving = true
          end
        end,
      })
      vim.api.nvim_create_autocmd("User", {
        pattern = "AutoSaveWritePost",
        callback = function(args)
          if args.data and args.data.saved_buffer then
            vim.b[args.data.saved_buffer].autosaving = false
          end
        end,
      })
    end,
    opts = {
      debounce_delay = 2500,
      trigger_events = {
        immediate_save = { "BufLeave", "FocusLost", "QuitPre", "VimSuspend" },
        defer_save = { "InsertLeave", "TextChanged" },
      },
      condition = function(buf)
        local ft = vim.bo[buf].filetype
        return ft ~= "gitcommit" and ft ~= "gitrebase" and ft ~= "TelescopePrompt" and ft ~= "NvimTree"
      end,
    },
  },

  -- Pane movement (Ctrl-h/j/k/l by default; configured in keys.conf).
  {
    "christoomey/vim-tmux-navigator",
    cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight" },
    keys = agvim_keys.lazy {
      { "pane_left", "<cmd>TmuxNavigateLeft<cr>", desc = "Window left", fallback = "Ctrl-h" },
      { "pane_down", "<cmd>TmuxNavigateDown<cr>", desc = "Window down", fallback = "Ctrl-j" },
      { "pane_up", "<cmd>TmuxNavigateUp<cr>", desc = "Window up", fallback = "Ctrl-k" },
      { "pane_right", "<cmd>TmuxNavigateRight<cr>", desc = "Window right", fallback = "Ctrl-l" },
    },
  },

  {
    "folke/trouble.nvim",
    cmd = "Trouble",
    opts = {},
    keys = agvim_keys.lazy {
      { "trouble_all", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (Trouble)", fallback = "<Leader>qq" },
      { "trouble_buffer", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Buffer Diagnostics (Trouble)", fallback = "<Leader>qb" },
      { "trouble_symbols", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols (Trouble)", fallback = "<Leader>cs" },
      { "trouble_lsp", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "LSP refs/defs (Trouble)", fallback = "<Leader>cl" },
      { "trouble_loclist", "<cmd>Trouble loclist toggle<cr>", desc = "Location List (Trouble)", fallback = "<Leader>ql" },
      { "trouble_quickfix", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix List (Trouble)", fallback = "<Leader>qf" },
    },
  },

  {
    "folke/todo-comments.nvim",
    event = "User FilePost",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = { throttle = 500 },
  },

  {
    "lukas-reineke/indent-blankline.nvim",
    opts = {
      exclude = {
        buftypes = { "terminal", "nofile", "quickfix", "prompt" },
      },
    },
    config = function(_, opts)
      local ibl = require "ibl"
      ibl.setup(opts)
      local hooks = require "ibl.hooks"
      hooks.register(hooks.type.ACTIVE, function(bufnr)
        local name = vim.api.nvim_buf_get_name(bufnr)
        if name ~= "" then
          local st = vim.uv.fs_stat(name)
          if st and st.size > 200 * 1024 then
            return false
          end
        end
        return true
      end)
    end,
  },

  -- Project-wide search and replace, with regex.
  {
    "MagicDuck/grug-far.nvim",
    cmd = "GrugFar",
    opts = {},
  },

  { "tpope/vim-fugitive", cmd = { "Git", "G", "Gdiffsplit" } },

  -- VS Code's Source Control view: every changed file in a list, side-by-side
  -- diffs, stage/unstage with `-`, and file history. Good for reviewing what an
  -- agent changed.
  {
    "sindrets/diffview.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    keys = agvim_keys.lazy {
      -- Alt-g opens / closes it from anywhere, agent terminals included (keys.conf: nvim_git_diff).
      {
        "nvim_git_diff",
        function()
          if require("diffview.lib").get_current_view() then
            vim.cmd "DiffviewClose"
          else
            vim.cmd "stopinsert"
            -- In a worktree (lib/worktree), everything since it branched off,
            -- committed or not; elsewhere what isn't committed yet.
            local base = vim.env.AGVIM_BASE
            if base and base ~= "" then
              local fork = vim.trim(vim.fn.system { "git", "merge-base", base, "HEAD" })
              vim.cmd("DiffviewOpen " .. (vim.v.shell_error == 0 and fork or vim.fn.fnameescape(base)))
            else
              vim.cmd "DiffviewOpen"
            end
          end
        end,
        mode = { "n", "t" },
        desc = "Git: show / hide all changes",
        fallback = "Alt-g",
      },
      { "git_diff_open", "<cmd>DiffviewOpen<cr>", desc = "Git: view all changes", fallback = "<Leader>gv" },
      { "git_diff_close", "<cmd>DiffviewClose<cr>", desc = "Git: close changes view", fallback = "<Leader>gV" },
      { "git_file_history", "<cmd>DiffviewFileHistory %<cr>", desc = "Git: this file's history", fallback = "<Leader>gf" },
      { "git_project_history", "<cmd>DiffviewFileHistory<cr>", desc = "Git: project history", fallback = "<Leader>gF" },
    },
    opts = {
      hooks = {
        -- `gd` starts Neovim just for the changes view; closing it quits.
        view_closed = function()
          if vim.g.diff_only then
            vim.cmd "qall"
          end
        end,
      },
    },
  },
}
