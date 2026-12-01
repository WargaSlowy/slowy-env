require "nvchad.autocmds"

local aug = vim.api.nvim_create_augroup("TuiSetup", { clear = true })

-- persist fillchars across base46 recompiles
local function apply_fillchars()
  vim.opt.fillchars = {
    eob = " ",
    vert = " ",
    horiz = " ",
    vertright = " ",
    vertleft = " ",
    horizup = " ",
    horizdown = " ",
  }
end

vim.api.nvim_create_autocmd("User", {
  group = aug,
  pattern = "NvThemeReload",
  callback = function()
    apply_fillchars()
    vim.api.nvim_set_hl(0, "WinSeparator", { fg = vim.api.nvim_get_hl(0, { name = "one_bg" }).fg })
  end,
})

apply_fillchars()

-- NvimTree panel title via winbar
vim.api.nvim_create_autocmd("BufEnter", {
  group = aug,
  pattern = "*",
  callback = function()
    if vim.bo.filetype == "NvimTree" then
      vim.wo.winbar = "  Files"
    end
  end,
})
