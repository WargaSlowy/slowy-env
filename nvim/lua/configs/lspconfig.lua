local util = require("lspconfig.util")

require("nvchad.configs.lspconfig").defaults()

-- Global LSP float borders
local servers = { "gopls","ts_ls", "html", "cssls", "clangd", "basedpyright", "neocmake", "zls",
  "lua_ls",
  "nim_langserver", "docker_language_server", "powershell_es", "bashls", "jdtls", "dockerls", "rust_analyzer", "nimlangserver" }

vim.lsp.config("basedpyright", {
  root_dir = function(bufnr, on_dir)
    local fname = vim.api.nvim_buf_get_name(bufnr)
    local root = util.root_pattern(
      ".git",
      "pyproject.toml",
      "setup.py",
      "setup.cfg",
      "requirements.txt",
      ".venv",
      "Pipfile"
    )(fname)
    on_dir(root or vim.fn.fnamemodify(fname, ":h"))
  end,

  settings = {
    basedpyright = {
      analysis = {
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = "openFilesOnly",
        extraPaths = { vim.fn.getcwd() },
        inlayHints = {
          variableTypes = true,
          functionReturnTypes = true,
          callArgumentNames = true,
          genericTypes = true,
        },
      },
    },
    python = {
      venvPath = ".",
      venv = ".venv",
    },
  },
})

vim.lsp.config.bashls = {
  cmd = { "bash-language-server", "start" }
}

vim.lsp.config.nim_langserver = {
  cmd = { "nimlangserver" },
  filetypes = { "nim" },
  root_dir = function(bufnr, on_dir)
    local fname = vim.api.nvim_buf_get_name(bufnr)
    on_dir(
      util.root_pattern '*.nimble' (fname) or vim.fs.dirname(vim.fs.find('.git', { path = fname, upward = true })[1])
    )
  end
}

vim.lsp.config("clangd", {
  filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "cppm" },

  root_dir = function(bufnr, on_dir)
    local fname = vim.api.nvim_buf_get_name(bufnr)
    if fname == "" then
      on_dir(vim.uv.cwd())
      return
    end

    -- clangd only looks for the DB at its root, never in build subdirectories
    local dir = vim.fs.dirname(fname)
    while dir do
      local db = vim.fn.glob(dir .. "/compile_commands.json", true, true)[1]
        or vim.fn.glob(dir .. "/build*/compile_commands.json", true, true)[1]
      if db then
        on_dir(vim.fs.dirname(db))
        return
      end
      local parent = vim.fs.dirname(dir)
      if parent == dir then break end
      dir = parent
    end

    on_dir(vim.fs.root(fname, { ".clangd", "CMakeLists.txt", "meson.build", "Makefile", ".git" })
      or vim.fs.dirname(fname))
  end,

  cmd = {
    "clangd",
    "--background-index",
    "--clang-tidy",
    "--header-insertion=iwyu",
    "--completion-style=detailed",
    "--all-scopes-completion",
    "--function-arg-placeholders",
    "--pch-storage=memory",
    "--fallback-style=llvm",
  },

  init_options = {
    usePlaceholders = true,
    completeUnimported = true,
    clangdFileStatus = true,
    fallbackFlags = { "-Iinclude" },
  },
})

vim.lsp.enable(servers)

-- read :h vim.lsp.config for changing options of lsp servers
