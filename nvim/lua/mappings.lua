require "nvchad.mappings"

local map = vim.keymap.set

map("n", ";", ":", { desc = "CMD enter command mode" })
map("i", "jk", "<ESC>")

-- Telescope (NvChad provides <leader>f* group)
map("n", "<leader>ff", function() require("telescope.builtin").find_files() end, { desc = "Find Files" })
map("n", "<leader>fg", function() require("telescope.builtin").live_grep() end, { desc = "Live Grep" })
map("n", "<leader>fb", function() require("telescope.builtin").buffers() end, { desc = "Buffers" })
map("n", "<leader>fh", function() require("telescope.builtin").help_tags() end, { desc = "Help" })
map("n", "<leader>fr", function() require("telescope.builtin").oldfiles() end, { desc = "Recent Files" })
map("n", "<leader>fc", function() require("telescope.builtin").commands() end, { desc = "Commands" })
map("n", "<leader>fk", function() require("telescope.builtin").keymaps() end, { desc = "Keymaps" })
map("n", "<leader><leader>", function() require("telescope.builtin").commands() end, { desc = "Command Palette" })

-- Git (snacks)
map("n", "<leader>gg", function() Snacks.lazygit() end, { desc = "LazyGit" })
map("n", "<leader>gb", function() require("telescope.builtin").git_branches() end, { desc = "Git Branches" })
map("n", "<leader>gl", function() require("telescope.builtin").git_commits() end, { desc = "Git Log" })
map("n", "<leader>gf", function() require("telescope.builtin").git_bcommits() end, { desc = "Git File History" })

-- Terminal (snacks)
map("n", "<leader>tt", function() Snacks.terminal() end, { desc = "Floating Terminal" })
map("t", "<Esc>", function()
  local cur_buf = vim.api.nvim_get_current_buf()
  local ft = vim.bo[cur_buf].filetype
  if ft == "snacks_terminal" then
    vim.cmd("stopinsert")
  else
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
  end
end, { desc = "Escape terminal" })

-- Triforce
map("n", "<leader>tp", function() require("triforce").show_profile() end, { desc = "Triforce Profile" })

-- File explorer (nvim-tree, keep existing)
map("n", "<leader>e", function()
  require("nvim-tree.api").tree.toggle({ focus = true })
end, { desc = "File Explorer" })
map("n", "<C-n>", function()
  require("nvim-tree.api").tree.toggle()
end, { desc = "nvimtree toggle" })

-- Buffer navigation
map("n", "H", "<cmd>bprevious<CR>", { desc = "Previous Buffer" })
map("n", "L", "<cmd>bnext<CR>", { desc = "Next Buffer" })
map("n", "<leader>bd", function() Snacks.bufdelete() end, { desc = "Delete Buffer" })

-- LSP
map("n", "K", vim.lsp.buf.hover, { desc = "LSP Hover" })
map("n", "gd", vim.lsp.buf.definition, { desc = "Go to Definition" })
map("n", "gD", vim.lsp.buf.declaration, { desc = "Go to Declaration" })
map("n", "gr", vim.lsp.buf.references, { desc = "References" })
map("n", "gi", vim.lsp.buf.implementation, { desc = "Go to Implementation" })
map("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "Code Action" })
map("n", "<leader>rn", vim.lsp.buf.rename, { desc = "Rename" })
map("n", "[d", function() vim.diagnostic.jump({ count = -1 }) end, { desc = "Previous Diagnostic" })
map("n", "]d", function() vim.diagnostic.jump({ count = 1 }) end, { desc = "Next Diagnostic" })

-- Inlay hints toggle
map("n", "<leader>ih", function()
  vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 }), { bufnr = 0 })
end, { desc = "Toggle Inlay Hints" })

-- Mouse context menu (keep existing)
map({ "n", "v" }, "<RightMouse>", function()
  require('menu.utils').delete_old_menus()
  vim.cmd.exec '"normal! \\<RightMouse>"'
  local buf = vim.api.nvim_win_get_buf(vim.fn.getmousepos().winid)
  local options = vim.bo[buf].ft == "NvimTree" and "nvimtree" or "default"
  require("menu").open(options, { mouse = true })
end, {})

-- Smooth scroll (keep existing)
map({ "n", "v" }, "<ScrollWheelUp>", function()
  require("neoscroll").scroll(-5, { move_cursor = false, duration = 60 })
end)
map({ "n", "v" }, "<ScrollWheelDown>", function()
  require("neoscroll").scroll(5, { move_cursor = false, duration = 60 })
end)
