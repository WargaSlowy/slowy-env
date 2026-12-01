return {
  {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = require "configs.snacks",
  },

  {
    "stevearc/conform.nvim",
    -- event = 'BufWritePre', -- uncomment for format on save
    opts = require "configs.conform",
  },

  -- These are some examples, uncomment them if you want to see them work!
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  -- test new blink
  -- { import = "nvchad.blink.lazyspec" },

  -- {
  -- 	"nvim-treesitter/nvim-treesitter",
  -- 	opts = {
  -- 		ensure_installed = {
  -- 			"vim", "lua", "vimdoc",
  --      "html", "css"
  -- 		},
  -- 	},
  -- },

  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    ---@module "ibl"
    ---@type ibl.config
    opts = {},
    enabled = false,
  },

  {
    'vyfor/cord.nvim',
    event = "VeryLazy",
    config = function()
      require "configs.discord"
    end,
  },
  {
    "nvchad/minty",
    lazy = true,
    config = function()
      require "configs.minty"
    end,
  },

  { "nvchad/showkeys", cmd = "ShowkeysToggle", opts = { position = "top-center" } },
  {
    "nvzone/typr",
    dependencies = "nvzone/volt",
    opts = {},
    cmd = { "Typr", "TyprStats" },
  },

  {
    "shellRaining/hlchunk.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require "configs.chunk"
    end
  },

  { "nvzone/volt",     lazy = true },
  { "nvzone/menu",     lazy = true },

  {
    "nvzone/timerly",
    dependencies = 'nvzone/volt',
    cmd = "TimerlyToggle",
    opts = {} -- optional
  },

  -- explorer panel: standard sidebar split
  -- ponytail: opening via `nvim .` bypasses sidebar, use <C-n>
  {
    "nvim-tree/nvim-tree.lua",
    opts = function()
      local opts = require "nvchad.configs.nvimtree"
      opts.view.width = 32
    end,
  },

  {
    "nvzone/floaterm",
    dependencies = "nvzone/volt",
    opts = {},
    cmd = "FloatermToggle",
  },

  { 'Civitasv/cmake-tools.nvim', opts = {} },

  {
    "slowy07/mywpm.nvim",
    dependencies = "nvzone/volt",
    event = "VeryLazy",
    config = function()
      require "configs.mywpm"
    end
  },

  -- test new blink
  -- { import = "nvchad.blink.lazyspec" },

  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
  },

  {
    "gisketch/triforce.nvim",
    dependencies = {
      "nvzone/volt",
    },
    config = function()
      require "configs.triforce"
    end,
  },

  -- todo nvim
  {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    lazy = false,
    config = function()
      require "configs.todo"
    end
  },

  -- trouble nvim
  {
    "folke/trouble.nvim",
    opts = {},
    lazy = false,
    cmd = "Trouble",
  },

  {
    "OXY2DEV/markview.nvim",
    lazy = false,
},

{
  'richwomanbtc/overleaf.nvim',
lazy = false,
  config = function()
    require('overleaf').setup({
      cookie = 's%3A752DdyZE89sWKTeSg267rCa6kX9pPoxE.pIYlmst60FSjHwqCVNnRo7qxpFlTmnD3jFU6dgBLYh8',
    })
  end,
  build = 'cd node && npm install',
},

 {
  "karb94/neoscroll.nvim",
  lazy = false,
},

{ 'wakatime/vim-wakatime', lazy = false }

-- rustacea nvim
-- {
--   'mrcjkb/rustaceanvim',
--   -- To avoid being surprised by breaking changes,
--   -- I recommend you set a version range
--   version = '^9',
--   -- This plugin implements proper lazy-loading (see :h lua-plugin-lazy).
--   -- No need for lazy.nvim to lazy-load it.
--   lazy = false,
-- }

}
