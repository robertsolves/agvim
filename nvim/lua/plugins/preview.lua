local keys = require "configs.keys"

return {
  {
    -- Images inside the terminal (kitty graphics, also through tmux). Opening a
    -- .png/.jpg/.gif/.webp shows the picture. SVGs open as editable XML; Space pi
    -- shows the rendered image in a float. Needs ImageMagick for SVG/JPG.
    "folke/snacks.nvim",
    cond = function()
      return not vim.g.diff_only and #vim.api.nvim_list_uis() > 0
    end,
    event = { "BufReadPre *.png,*.jpg,*.jpeg,*.gif,*.bmp,*.webp,*.tiff,*.heic,*.avif,*.ico,*.icns" },
    opts = {
      image = {
        enabled = true,
        -- No "svg" here, so .svg files open as text.
        formats = { "png", "jpg", "jpeg", "gif", "bmp", "webp", "tiff", "heic", "avif", "ico", "icns" },
        doc = { enabled = true, inline = false, float = true },
      },
    },
    config = function(_, opts)
      -- Neovim runs in a project's tmux, shown inside the projects bar's tmux
      -- (tmux/projects.conf). snacks wraps image data for one tmux; wrap it once
      -- more so the outer one passes it on, when the terminal around the bar can
      -- show it (kitty's graphics protocol).
      if vim.env.TMUX then
        local outer = vim.fn.system { "tmux", "-L", "projects", "list-clients", "-F", "#{client_termname}" }
        if outer:match "kitty" or outer:match "ghostty" then
          vim.env.SNACKS_KITTY = "1"
          local terminal = require "snacks.image.terminal"
          terminal.write = function(data)
            data = terminal.transform and terminal.transform(data) or data
            data = "\027Ptmux;" .. data:gsub("\027", "\027\027") .. "\027\\"
            if vim.api.nvim_ui_send then
              vim.api.nvim_ui_send(data)
            else
              io.stdout:write(data)
            end
          end
        end
      end
      require("snacks").setup(opts)
      local buf = vim.api.nvim_get_current_buf()
      local name = vim.api.nvim_buf_get_name(buf):lower()
      local ext = name:match "%.([^.]+)$"
      if ext and vim.tbl_contains(opts.image.formats, ext) then
        vim.schedule(function()
          if vim.api.nvim_buf_is_valid(buf) then
            require("snacks.image.buf").attach(buf)
          end
        end)
      end
    end,
    keys = keys.lazy {
      {
        "preview_image",
        function()
          require("configs.svg_preview").preview()
        end,
        desc = "Preview this SVG / image under cursor",
        fallback = "<Leader>pi",
      },
    },
  },

  {
    -- Live preview in the browser: SVG (including SMIL animation), HTML with CSS
    -- and JS, Markdown. SVG and Markdown update as you type; HTML on save.
    "brianhuster/live-preview.nvim",
    cmd = "LivePreview",
    keys = keys.lazy {
      { "preview_browser", "<cmd>LivePreview start<cr>", desc = "Preview in browser", fallback = "<Leader>pv" },
      { "preview_close", "<cmd>LivePreview close<cr>", desc = "Close browser preview", fallback = "<Leader>pc" },
    },
  },

  -- Each nesting level of brackets in its own colour (JSON, TOML, code).
  {
    "HiPhish/rainbow-delimiters.nvim",
    event = "User FilePost",
    main = "rainbow-delimiters.setup",
    opts = {
      condition = function(bufnr)
        if vim.bo[bufnr].buftype ~= "" then
          return false
        end
        local name = vim.api.nvim_buf_get_name(bufnr)
        if name ~= "" then
          local st = vim.uv.fs_stat(name)
          if st and st.size > 200 * 1024 then
            return false
          end
        end
        return true
      end,
    },
  },
}
