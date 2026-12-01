-- Everblush light — faithful inversion of base46's everblush.lua
-- (same accent hues, lightened for light backgrounds).
-- Lives in the user config dir so it survives :Lazy updates and is picked up
-- via require("base46.themes.everblush_light") from the runtimepath.

local M = {}

M.base_30 = {
  white = "#232a2d",
  darker_black = "#f0f2f1",
  black = "#e8e9e7", -- nvim bg
  black2 = "#e2e4e2",
  one_bg = "#dbdddb",
  one_bg2 = "#d4d6d4",
  one_bg3 = "#ccd0ce",
  grey = "#91999c",
  grey_fg = "#7f878a",
  grey_fg2 = "#747c80",
  light_grey = "#747c80",
  red = "#e57474",
  baby_pink = "#e07a7a",
  pink = "#ee9cdd",
  line = "#c7cbc9", -- for lines like vertsplit
  green = "#7cbd6e",
  vibrant_green = "#6fb363",
  nord_blue = "#58a1dc",
  blue = "#58a1dc",
  yellow = "#d4a84b",
  sun = "#d6b04f",
  purple = "#b36cc8",
  dark_purple = "#a55fb8",
  teal = "#55adad",
  orange = "#cb8a28",
  cyan = "#55adad",
  statusline_bg = "#e5e7e5",
  lightbg = "#d3d6d4",
  lightbg2 = "#d8dbd9",
  pmenu_bg = "#7cbd6e",
  folder_bg = "#58a1dc",
}

M.base_16 = {
  base00 = "#e8e9e7",
  base01 = "#dbdddb",
  base02 = "#d4d6d4",
  base03 = "#c7cbc9",
  base04 = "#91999c",
  base05 = "#232a2d",
  base06 = "#1b2226",
  base07 = "#232a2d",
  base08 = "#e57474",
  base09 = "#cb8a28",
  base0A = "#d4a84b",
  base0B = "#7cbd6e",
  base0C = "#55adad",
  base0D = "#58a1dc",
  base0E = "#b36cc8",
  base0F = "#d95c5c",
}

M.type = "light"

M = require("base46").override_theme(M, "everblush_light")

return M