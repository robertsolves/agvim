local keys = require "configs.keys"

return {
  {
    -- Claude Code's IDE integration (same protocol as the VS Code extension):
    -- Claude sees your selection and open file, and shows its edits as diffs here.
    -- <leader>tc runs Claude in a new tmux tab, already connected;
    -- <leader>ac opens it on the right instead. Anywhere else, `claude` then /ide.
    "coder/claudecode.nvim",
    event = "VeryLazy",
    cond = function()
      return not vim.g.diff_only and #vim.api.nvim_list_uis() > 0
    end,
    opts = {
      log_level = "warn", -- not "info": it printed on every start and exit
      terminal = { provider = "native", split_side = "right", split_width_percentage = 0.4 },
    },
    keys = keys.lazy {
      { "claude_toggle", "<cmd>ClaudeCode<cr>", desc = "Claude: toggle", fallback = "<Leader>ac" },
      { "claude_focus", "<cmd>ClaudeCodeFocus<cr>", desc = "Claude: focus", fallback = "<Leader>af" },
      { "claude_resume", "<cmd>ClaudeCode --resume<cr>", desc = "Claude: resume", fallback = "<Leader>ar" },
      { "claude_continue", "<cmd>ClaudeCode --continue<cr>", desc = "Claude: continue", fallback = "<Leader>aC" },
      { "claude_add_file", "<cmd>ClaudeCodeAdd %<cr>", desc = "Claude: add file", fallback = "<Leader>ab" },
      { "claude_send", "<cmd>ClaudeCodeSend<cr>", mode = "v", desc = "Claude: send selection", fallback = "<Leader>as" },
      { "claude_accept", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Claude: accept diff", fallback = "<Leader>aa" },
      { "claude_deny", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Claude: reject diff", fallback = "<Leader>ad" },
    },
  },
}
