-- Everything Mason installs. Rust's rust-analyzer comes from rustup, Swift's
-- sourcekit-lsp and lldb-dap from Xcode, Dart's server from the Flutter SDK.
local mason_packages = {
  -- Lua (this config)
  "lua-language-server",
  "stylua",
  -- Python
  "basedpyright",
  "ruff",
  "debugpy",
  -- TypeScript / JavaScript
  "vtsls",
  "eslint-lsp",
  "prettierd",
  "js-debug-adapter",
  -- Rust, Bevy, Slint
  "codelldb",
  "wgsl-analyzer",
  "slint-lsp",
  -- Flutter's android/ (Kotlin, Gradle .kts, XML) and windows/linux runners (CMake)
  "kotlin-lsp",
  "lemminx",
  "neocmakelsp",
  -- Google Cloud / AWS
  "terraform-ls",
  "tflint",
  "dockerfile-language-server",
  "docker-compose-language-service",
  -- Config, docs, shell
  "json-lsp",
  "yaml-language-server",
  "taplo",
  "html-lsp",
  "css-lsp",
  "bash-language-server",
  "shfmt",
  "marksman",
}

return {
  {
    "b0o/SchemaStore.nvim",
    lazy = true,
  },

  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    cmd = { "MasonToolsInstall", "MasonToolsInstallSync", "MasonToolsUpdate", "MasonToolsUpdateSync" },
    opts = { ensure_installed = mason_packages, run_on_start = false },
    -- Only load Mason when a tool is actually missing (zero idle CPU/RAM otherwise).
    init = function()
      if vim.g.diff_only or #vim.api.nvim_list_uis() == 0 then
        return
      end
      local pkg_dir = vim.fn.stdpath "data" .. "/mason/packages/"
      for _, pkg in ipairs(mason_packages) do
        if not vim.uv.fs_stat(pkg_dir .. pkg) then
          vim.schedule(function()
            require("lazy").load { plugins = { "mason-tool-installer.nvim" } }
          end)
          break
        end
      end
    end,
    config = function(_, opts)
      -- Mason builds Python tools with the first python3 on PATH. Homebrew's Python 3.15
      -- on macOS 26 makes venvs without pip (platform.mac_ver() is empty), so put an
      -- older working Python first, for this Neovim.
      vim.fn.system { "python3", "-c", "import platform, sys; sys.exit(0 if platform.mac_ver()[0] else 1)" }
      if vim.v.shell_error ~= 0 then
        for _, version in ipairs { "3.14", "3.13", "3.12" } do
          local python = vim.fn.exepath("python" .. version)
          if python ~= "" then
            local shim = vim.fn.stdpath "cache" .. "/agvim-python"
            vim.fn.mkdir(shim, "p")
            vim.uv.fs_unlink(shim .. "/python3")
            vim.uv.fs_symlink(python, shim .. "/python3")
            vim.env.PATH = shim .. ":" .. vim.env.PATH
            break
          end
        end
      end
      local installer = require "mason-tool-installer"
      installer.setup(opts)
      installer.run_on_start()
    end,
  },

  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = { "ConformInfo", "FormatToggle" },
    opts = function()
      return require "configs.conform"
    end,
  },

  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    event = { "BufReadPre", "BufNewFile" },
    cmd = { "TSInstall", "TSUpdate", "TSUninstall" },
    build = ":TSUpdate",
    config = function()
      if vim.g.diff_only or #vim.api.nvim_list_uis() == 0 then
        return
      end
      local parser_dir = vim.fn.stdpath "data" .. "/site/parser/"
      local missing = {}
      for _, lang in ipairs(require "configs.treesitter_parsers") do
        if not vim.uv.fs_stat(parser_dir .. lang .. ".so") then
          missing[#missing + 1] = lang
        end
      end
      if #missing > 0 then
        require("nvim-treesitter").install(missing)
      end
    end,
  },
}
