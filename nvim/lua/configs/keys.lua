-- Reads keys.conf (and optional ~/.config/agvim/keys.conf overrides) so every
-- AgVim keybinding—workspace and Neovim alike—can be customized from one file.
local M = {}

local repo = vim.fn.fnamemodify(vim.fn.resolve(vim.fn.stdpath "config"), ":h")
local defaults_path = repo .. "/keys.conf"
local user_path = vim.env.AGVIM_KEYS_FILE or vim.fn.expand "~/.config/agvim/keys.conf"

local raw = {}

local function load_file(file)
  if vim.fn.filereadable(file) ~= 1 then
    return
  end
  for _, line in ipairs(vim.fn.readfile(file)) do
    local trimmed = vim.trim(line)
    if trimmed ~= "" and not trimmed:match "^#" and not trimmed:match "^%[" then
      local k, v = trimmed:match "^([^=%s]+)%s*=%s*(.-)%s*$"
      if k and v then
        raw[k] = v
      end
    end
  end
end

load_file(defaults_path)
load_file(user_path)

local special = {
  left = "Left",
  right = "Right",
  up = "Up",
  down = "Down",
  space = "Space",
  tab = "Tab",
  enter = "CR",
  ["return"] = "CR",
  bspace = "BS",
  backspace = "BS",
  del = "Del",
  delete = "Del",
  ins = "Insert",
  insert = "Insert",
  esc = "Esc",
  escape = "Esc",
  home = "Home",
  ["end"] = "End",
  pageup = "PageUp",
  pgup = "PageUp",
  pagedown = "PageDown",
  pgdn = "PageDown",
}

local function to_nvim(tok)
  if not tok or tok == "" or tok == "-" then
    return nil
  end
  -- Already in Neovim angle-bracket notation (e.g. <Leader>tn, <C-h>).
  if tok:match "^<[Ll]eader>" then
    return tok
  end
  -- Shorthand Leader-tn -> <Leader>tn.
  if tok:match "^[Ll]eader%-" then
    return "<Leader>" .. tok:sub(8)
  end
  local rest = tok
  local mods = {}
  while #rest > 1 do
    local head, tail = rest:match "^([A-Za-z]+)%-(.+)$"
    if not head then
      break
    end
    local low = head:lower()
    if low == "cmd" or low == "prefix" then
      return nil -- workspace-only key
    elseif low == "ctrl" or low == "control" then
      table.insert(mods, "C")
      rest = tail
    elseif low == "alt" or low == "opt" or low == "option" or low == "meta" then
      table.insert(mods, "M")
      rest = tail
    elseif low == "shift" then
      table.insert(mods, "S")
      rest = tail
    else
      break
    end
  end
  local low = rest:lower()
  local is_fn = low:match "^f%d+$"
  local sp = special[low] or (is_fn and rest:upper())
  if #mods > 0 or sp then
    local base = sp or rest
    return "<" .. table.concat(mods, "-") .. (#mods > 0 and "-" or "") .. base .. ">"
  end
  return rest
end

-- All Neovim key strings bound to `action` (empty table if disabled with `-`).
function M.list(action, fallback)
  local val = raw[action]
  if val == nil then
    val = fallback
  end
  if not val or val == "" or val == "-" then
    return {}
  end
  local out = {}
  for tok in val:gmatch "%S+" do
    local k = to_nvim(tok)
    if k then
      table.insert(out, k)
    end
  end
  return out
end

-- First Neovim key for `action`, or nil if disabled.
function M.first(action, fallback)
  return M.list(action, fallback)[1]
end

-- Map every Neovim key listed for `action`.
function M.map(mode, action, rhs, opts, fallback)
  for _, lhs in ipairs(M.list(action, fallback)) do
    vim.keymap.set(mode, lhs, rhs, opts)
  end
end

-- Expand `{ action, rhs, desc = ..., mode = ... }` specs into a Lazy.nvim `keys` table.
function M.lazy(specs)
  local out = {}
  for _, spec in ipairs(specs) do
    for _, lhs in ipairs(M.list(spec[1], spec.fallback)) do
      local entry = { lhs, spec[2], desc = spec.desc, mode = spec.mode }
      table.insert(out, entry)
    end
  end
  return out
end

return M
