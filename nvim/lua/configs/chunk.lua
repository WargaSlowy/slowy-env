require("hlchunk").setup({
  chunk = {
    enable = true,
    chars = {
      horizontal_line = "─",
      vertical_line = "│",
      left_top = "┌",
      left_bottom = "└",
      right_arrow = "─",
    },
  },
  indent = {
    enable = true,
    use_treesitter = true,
    chars = { "│", "┆", "┊" },
    ahead_lines = 10,
  },
})
