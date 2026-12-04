-- Follows the quickshell/slowy colorscheme from ~/.local/state/rice/slowy.json.
-- Theme.apply() writes lua/themes/slowy_generated.lua for the active scheme.
local M = {}

local state = vim.fn.expand "~/.local/state/rice/slowy.json"
local gen = vim.fn.expand "~/.config/nvim/lua/themes/slowy_generated.lua"
local applied -- content of the theme last applied: same-name schemes (everforest, gruvbox_dark) differ only here

local function read_scheme()
  local file = io.open(state, "r")
  if not file then
    return "everblush"
  end
  local text = file:read "*a"
  file:close()
  local ok, data = pcall(vim.json.decode, text)
  if ok and type(data.scheme) == "string" and data.scheme ~= "" then
    return data.scheme
  end
  return "everblush"
end

function M.current()
  local scheme = read_scheme()
  if scheme == "aphelion" then
    return "aphelion"
  end
  if scheme == "everblush" then
    return "everblush"
  end
  return "slowy_generated"
end

-- Content of the generated theme; text is the identity, so identical rewrites (rounding,
-- wallpaper) never reload, and everforest -> gruvbox_dark (same "slowy_generated" name) always does.
local function stamp()
  local f = io.open(gen, "r")
  if not f then
    return ""
  end
  local text = f:read "*a"
  f:close()
  return text
end

function M.apply()
  local now = stamp()
  if now == applied then
    return
  end
  applied = now
  local scheme = M.current()
  pcall(function()
    require("nvchad.themes.utils").reload_theme(scheme)
  end)
end

function M.watch()
  local uv = vim.uv or vim.loop
  applied = stamp()
  -- two events: slowy.json (the scheme changed) and the theme file Theme.apply() writes from
  -- it. Either order works — the stamp dedupes the pair, so a manual :th survives an idle
  -- slowy.json touch and the reload always sees the written file, never a stale one.
  local watchers = {}
  local function on(dir, want)
    local h = uv.new_fs_event()
    if not h then
      return
    end
    h:start(dir, {}, vim.schedule_wrap(function(err, filename)
      if not err and (not filename or filename == want) then
        M.apply()
      end
    end))
    table.insert(watchers, h)
  end
  on(vim.fn.fnamemodify(state, ":h"), "slowy.json")
  on(vim.fn.fnamemodify(gen, ":h"), "slowy_generated.lua")
  M.watchers = watchers -- anchor the handles: an unreferenced fs_event could be collected

  -- base46 only compiles on a theme reload while init.lua dofiles the cache as-is, so a scheme
  -- changed while nvim was closed keeps the previous colors all session: reload once after
  -- startup (scheduled, plugins still loading during init) and let the stamp skip it if an
  -- event already applied the same content.
  applied = nil
  vim.schedule(M.apply)
end

return M
