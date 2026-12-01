-- slowy generated base46 theme — Theme.apply() writes, do not edit by hand
local M = {}

M.base_30 = {
  white = "#D3C6AA",
  darker_black = "#1E2326",
  black = "#1E2326",
  black2 = "#272E33",
  one_bg = "#272E33",
  one_bg2 = "#2E383C",
  one_bg3 = "#2E383C",
  grey = "#7A8478",
  grey_fg = "#9DA9A0",
  grey_fg2 = "#9DA9A0",
  light_grey = "#D3C6AA",
  red = "#E67E80",
  baby_pink = "#E67E80",
  pink = "#d699b6",
  line = "#2E383C",
  green = "#a7c080",
  vibrant_green = "#a7c080",
  nord_blue = "#7fbbb3",
  blue = "#7fbbb3",
  yellow = "#dbbc7f",
  sun = "#dbbc7f",
  purple = "#d699b6",
  dark_purple = "#d699b6",
  teal = "#83c092",
  orange = "#dbbc7f",
  cyan = "#83c092",
  statusline_bg = "#272E33",
  lightbg = "#2E383C",
  lightbg2 = "#272E33",
  pmenu_bg = "#2E383C",
  folder_bg = "#7fbbb3",
}

M.base_16 = {
  base00 = "#1E2326",
  base01 = "#272E33",
  base02 = "#2E383C",
  base03 = "#7A8478",
  base04 = "#9DA9A0",
  base05 = "#D3C6AA",
  base06 = "#D3C6AA",
  base07 = "#D3C6AA",
  base08 = "#E67E80",
  base09 = "#dbbc7f",
  base0A = "#dbbc7f",
  base0B = "#a7c080",
  base0C = "#83c092",
  base0D = "#7fbbb3",
  base0E = "#d699b6",
  base0F = "#E67E80",
}

M.type = "dark"

M = require("base46").override_theme(M, "slowy_generated")

return M
