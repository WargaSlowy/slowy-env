-- Glyph: black, white dots, one red. Mirrors glyph-rice Theme.qml (dark).
-- Select with the normal NvChad theme menu: <leader>th
local M = {}

M.base_30 = {
  white = "#F2F2F2",
  darker_black = "#000000",
  black = "#000000", -- nvim bg
  black2 = "#0E0E0E",
  one_bg = "#0E0E0E",
  one_bg2 = "#1A1A1A",
  one_bg3 = "#2A2A2A",
  grey = "#2A2A2A",
  grey_fg = "#8C8C8C",
  grey_fg2 = "#A3A3A3",
  light_grey = "#C9C9C9",
  red = "#D71921",
  baby_pink = "#F0434B",
  pink = "#B79BC2",
  line = "#2A2A2A",
  green = "#9BB59A",
  vibrant_green = "#B5CCB4",
  nord_blue = "#8EA3C2",
  blue = "#AABBD4",
  yellow = "#D9C38A",
  sun = "#E8D6A8",
  purple = "#B79BC2",
  dark_purple = "#CDB6D6",
  teal = "#8FB8B8",
  orange = "#E8D6A8",
  cyan = "#8FB8B8",
  statusline_bg = "#0E0E0E",
  lightbg = "#1A1A1A",
  lightbg2 = "#0E0E0E",
  pmenu_bg = "#F2F2F2",
  folder_bg = "#8C8C8C",
}

M.base_16 = {
  base00 = "#000000", -- default bg
  base01 = "#0E0E0E",
  base02 = "#2A2A2A", -- selection bg
  base03 = "#6E6E6E", -- comments
  base04 = "#8C8C8C", -- line numbers
  base05 = "#F2F2F2", -- default fg
  base06 = "#F7F7F7",
  base07 = "#FFFFFF",
  base08 = "#D71921", -- variables / errors
  base09 = "#D9C38A", -- numbers / constants
  base0A = "#8EA3C2", -- types / classes
  base0B = "#9BB59A", -- strings
  base0C = "#8FB8B8", -- escapes / support
  base0D = "#AABBD4", -- functions
  base0E = "#B79BC2", -- keywords
  base0F = "#F0434B", -- deprecated / tags
}

M.type = "dark"

M = require("base46").override_theme(M, "glyph")

return M
