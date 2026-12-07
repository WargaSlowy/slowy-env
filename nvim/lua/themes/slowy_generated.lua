-- slowy generated base46 theme — Theme.apply() writes, do not edit by hand
local M = {}

M.base_30 = {
  white = "#DADADA",
  darker_black = "#141B1E",
  black = "#141B1E",
  black2 = "#232A2D",
  one_bg = "#232A2D",
  one_bg2 = "#232A2D",
  one_bg3 = "#232A2D",
  grey = "#4A4A4A",
  grey_fg = "#B3B9B8",
  grey_fg2 = "#B3B9B8",
  light_grey = "#DADADA",
  red = "#E57474",
  baby_pink = "#E57474",
  pink = "#c47fd5",
  line = "#232A2D",
  green = "#8ccf7e",
  vibrant_green = "#8ccf7e",
  nord_blue = "#67b0e8",
  blue = "#67b0e8",
  yellow = "#e5c76b",
  sun = "#e5c76b",
  purple = "#c47fd5",
  dark_purple = "#c47fd5",
  teal = "#6cbfbf",
  orange = "#e5c76b",
  cyan = "#6cbfbf",
  statusline_bg = "#232A2D",
  lightbg = "#232A2D",
  lightbg2 = "#232A2D",
  pmenu_bg = "#232A2D",
  folder_bg = "#67b0e8",
}

M.base_16 = {
  base00 = "#141B1E",
  base01 = "#232A2D",
  base02 = "#232A2D",
  base03 = "#4A4A4A",
  base04 = "#B3B9B8",
  base05 = "#DADADA",
  base06 = "#DADADA",
  base07 = "#DADADA",
  base08 = "#E57474",
  base09 = "#e5c76b",
  base0A = "#e5c76b",
  base0B = "#8ccf7e",
  base0C = "#6cbfbf",
  base0D = "#67b0e8",
  base0E = "#c47fd5",
  base0F = "#E57474",
}

M.type = "dark"

M = require("base46").override_theme(M, "slowy_generated")

return M
