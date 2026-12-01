-- This file needs to have same structure as nvconfig.lua
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :(

---@type ChadrcConfig
local M = {}

M.base46 = {
  theme = require("configs.scheme").current(),
  hl_override = {
    Comment = { italic = true },
    ["@comment"] = { italic = true },
    -- WinSeparator = { fg = "one_bg" },
    -- FloatBorder = { fg = "blue" },
    -- NormalFloat = { bg = "dark" },
  },
}

M.nvdash = {
  load_on_startup = true,
  header = {
    "",
    "  NvChad",
    "",
  },
  buttons = {
    { txt = "  Find File", keys = "ff", cmd = "Telescope find_files" },
    { txt = "  Recent Files", keys = "fo", cmd = "Telescope oldfiles" },
    { txt = "  Find Word", keys = "fw", cmd = "Telescope live_grep" },
    { txt = "  Themes", keys = "th", cmd = "lua require('nvchad.themes').open()" },
    { txt = "  LazyGit", keys = "gg", cmd = "lua Snacks.lazygit()" },
    { txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },
    {
      txt = function()
        local stats = require("lazy").stats()
        local ms = math.floor(stats.startuptime) .. " ms"
        return "  Loaded " .. stats.loaded .. "/" .. stats.count .. " plugins in " .. ms
      end,
      hl = "NvDashFooter",
      no_gap = true,
      content = "fit",
    },
    { txt = "─", hl = "NvDashFooter", no_gap = true, rep = true },
  },
}

M.ui = {
  telescope = {
    style = "borderless",
  },
  tabufline = {
    enabled = false,
  },
  statusline = {
    theme = "minimal",
    order = { "%=","%=","%=", "%=", "mode", "file", "lsp" },
    separator_style = "round",
  },
  cmp = {
    style = "flat_dark",
  },
}

return M
