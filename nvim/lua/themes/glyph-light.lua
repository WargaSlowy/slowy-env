-- Glyph light: same layout, greys reversed, red unchanged. Mirrors glyph-rice Theme.qml (light).
-- Select with the normal NvChad theme menu: <leader>th
local M = {}

M.base_30 = {
  white = "#0B0B0B",
  darker_black = "#E9E9E9",
  black = "#E9E9E9", -- nvim bg
  black2 = "#F1F1F1",
  one_bg = "#F1F1F1",
  one_bg2 = "#D9D9D9",
  one_bg3 = "#D9D9D9",
  grey = "#D9D9D9",
  grey_fg = "#6E6E6E",
  grey_fg2 = "#5A5A5A",
  light_grey = "#4A4A4A",
  red = "#C4161E",
  baby_pink = "#A3141A",
  pink = "#70527C",
  line = "#D9D9D9",
  green = "#4F7350",
  vibrant_green = "#3F633F",
  nord_blue = "#46608A",
  blue = "#3F5A86",
  yellow = "#806A2E",
  sun = "#6B5724",
  purple = "#70527C",
  dark_purple = "#5A3E66",
  teal = "#3F6E6E",
  orange = "#8A5A2E",
  cyan = "#3F6E6E",
  statusline_bg = "#F1F1F1",
  lightbg = "#D9D9D9",
  lightbg2 = "#F1F1F1",
  pmenu_bg = "#0B0B0B",
  folder_bg = "#6E6E6E",
}

M.base_16 = {
  base00 = "#E9E9E9", -- default bg
  base01 = "#F1F1F1",
  base02 = "#D9D9D9", -- selection bg
  base03 = "#6E6E6E", -- comments
  base04 = "#5A5A5A", -- line numbers
  base05 = "#0B0B0B", -- default fg
  base06 = "#000000",
  base07 = "#000000",
  base08 = "#C4161E",
  base09 = "#806A2E",
  base0A = "#46608A",
  base0B = "#4F7350",
  base0C = "#3F6E6E",
  base0D = "#3F5A86",
  base0E = "#70527C",
  base0F = "#8A5A2E",
}

M.type = "light"

M = require("base46").override_theme(M, "glyph-light")

return M
