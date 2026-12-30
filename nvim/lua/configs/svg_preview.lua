-- Renders the current SVG buffer (unsaved edits included) to a PNG and shows it
-- in a float. Animated SMIL shows its first frame; use <leader>pv for the
-- animated version in the browser.
local M = {}

function M.preview()
  if vim.bo.filetype ~= "svg" then
    return Snacks.image.hover()
  end

  if vim.fn.executable "rsvg-convert" ~= 1 then
    vim.notify("rsvg-convert not found (brew install librsvg)", vim.log.levels.ERROR)
    return
  end
  local base = vim.fn.tempname()
  local svg_path = base .. ".svg"
  local png_path = base .. ".png"
  local title = " " .. vim.fn.expand "%:t" .. " "
  vim.fn.writefile(vim.api.nvim_buf_get_lines(0, 0, -1, false), svg_path)
  vim.system(
    { "rsvg-convert", "--width", "1000", "--keep-aspect-ratio", "-o", png_path, svg_path },
    { text = true },
    vim.schedule_wrap(function(result)
      vim.uv.fs_unlink(svg_path)
      if result.code ~= 0 then
        vim.uv.fs_unlink(png_path)
        vim.notify("rsvg-convert: " .. (result.stderr or "failed"), vim.log.levels.ERROR)
        return
      end

      local width = math.floor(vim.o.columns * 0.5)
      local height = math.floor(vim.o.lines * 0.6)
      local buf = vim.api.nvim_create_buf(false, true)
      vim.bo[buf].bufhidden = "wipe"
      vim.api.nvim_create_autocmd("BufWipeout", {
        buffer = buf,
        once = true,
        callback = function()
          vim.uv.fs_unlink(png_path)
        end,
      })
      vim.api.nvim_open_win(buf, true, {
        relative = "editor",
        width = width,
        height = height,
        row = math.floor((vim.o.lines - height) / 2),
        col = math.floor((vim.o.columns - width) / 2),
        border = "rounded",
        title = title,
      })
      Snacks.image.buf.attach(buf, { src = png_path })
      vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = buf, desc = "Close preview" })
      vim.keymap.set("n", "<Esc>", "<cmd>close<cr>", { buffer = buf, desc = "Close preview" })
    end)
  )
end

return M
