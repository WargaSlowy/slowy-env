-- Follows the quickshell/slowy colorscheme from ~/.local/state/rice/slowy.json.
-- Theme.apply() writes lua/themes/slowy_generated.lua for the active scheme.
local M = {}

local state = vim.fn.expand "~/.local/state/rice/slowy.json"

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

function M.apply()
  local scheme = M.current()
  local ok, nvconfig = pcall(require, "nvconfig")
  if not ok or nvconfig.base46.theme == scheme then
    return
  end
  pcall(function()
    require("nvchad.themes.utils").reload_theme(scheme)
  end)
end

function M.watch()
  local uv = vim.uv or vim.loop
  local watcher = uv.new_fs_event()
  if not watcher then
    return
  end
  watcher:start(vim.fn.fnamemodify(state, ":h"), {}, vim.schedule_wrap(function(err, filename)
    if err or (filename and filename ~= "slowy.json") then
      return
    end
    M.apply()
  end))
end

return M
