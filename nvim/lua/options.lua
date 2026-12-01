require "nvchad.options"

local M = {}



M.stbufnr = function()
  return vim.api.nvim_win_get_buf(vim.g.statusline_winid or 0)
end

-- add yours here!

local o = vim.o
o.cursorlineopt = "both" -- to enable cursorline!
vim.opt.relativenumber = true
vim.opt.list = true
vim.opt.listchars = {
  eol = '↴',
}

-- Statusline follows the active base46 theme, including theme-menu previews.
local function statusline_colors()
  local ok, c = pcall(dofile, vim.g.base46_cache .. "colors")
  c = ok and c or {}
  return {
    bg = c.black or "#000000",
    bar = c.black2 or "#0E0E0E",
    text = c.white or "#F2F2F2",
    dim = c.grey_fg or "#8C8C8C",
    line = c.one_bg3 or "#2A2A2A",
    accent = c.red or "#D71921",
    blue = c.blue or "#AABBD4",
    green = c.green or "#9BB59A",
    yellow = c.yellow or "#D9C38A",
    cyan = c.cyan or "#8FB8B8",
  }
end

local function apply_statusline_hl()
  local c = statusline_colors()
  _G.sl_colors = c
  local highlights = {
    Normal          = { fg = c.text, bg = c.bg },
    Separator       = { fg = c.bar, bg = c.bg },
    Separator2      = { fg = c.line, bg = c.bar },
    ModeText        = { fg = c.accent, bg = c.bar },
    PathText        = { fg = c.text, bg = c.bar },
    FileText        = { fg = c.text, bg = c.bar },
    FileType        = { fg = c.dim, bg = c.bar },
    BranchName      = { fg = c.dim, bg = c.bar },
    LineText        = { fg = c.text, bg = c.bar },
    ColumnText      = { fg = c.text, bg = c.bar },
    PercentageText  = { fg = c.text, bg = c.bar },
    TotalLineText   = { fg = c.dim, bg = c.bar },
    DiagnosticsText = { fg = c.blue, bg = c.bar },
    LSPColor        = { fg = c.green, bg = c.bar },

    DiagError       = { fg = c.red, bg = c.bar },
    DiagWarn        = { fg = c.yellow, bg = c.bar },
    DiagInfo        = { fg = c.blue, bg = c.bar },
    DiagHint        = { fg = c.green, bg = c.bar },
  }

  for group, opts in pairs(highlights) do
    vim.api.nvim_set_hl(0, group, opts)
  end
end

apply_statusline_hl()
vim.api.nvim_create_autocmd("User", { pattern = "NvThemeReload", callback = apply_statusline_hl })

_G.RecolorMode = function()
  local c = _G.sl_colors
  if not c then
    return ""
  end

  local color_map = {
    n = { c.text, c.bar },
    i = { c.accent, c.bar },
    R = { c.cyan, c.bg },
    v = { c.yellow, c.bar },
    V = { c.yellow, c.bg },
    c = { c.blue, c.bar },
    t = { c.blue, c.bg },
  }

  local hl = color_map[vim.fn.mode()]
  if hl then
    vim.api.nvim_set_hl(0, "ModeText", { fg = hl[1], bg = hl[2] })
  end
  return ""
end

_G.wpm_status = function()
  local ok, wpmkita = pcall(require, "mywpm")
  if not ok then
    return "WPM: not ok"
  end

  local wpm = wpmkita.get_wpm()
  if type(wpm) == "number" and wpm > 0 then
    if wpm > 45 then
      return ("󰈸 : %.0f WPM"):format(wpm)
    else
      return ("󰌌 : %.0f WPM"):format(wpm)
    end
  else
    return "󰌌"
  end
end

_G.SetFiletype = function(filetype)
  return (filetype == nil or filetype == "") and "unknown" or filetype
end

_G.file = function()
  local icon = "󰈤"
  local path = vim.api.nvim_buf_get_name(M.stbufnr())
  local name = (path == "" and "Empty") or path:match "([^/\\]+)[/\\]*$"

  if name ~= "Empty" then
    local devicons_present, devicons = pcall(require, "nvim-web-devicons")

    if devicons_present then
      local ft_icon = devicons.get_icon(name)
      icon = (ft_icon ~= nil and ft_icon) or icon
    end
  end

  return " " .. icon .. " " .. name
end

_G.git = function()
  if not vim.b[M.stbufnr()].gitsigns_head or vim.b[M.stbufnr()].gitsigns_git_status then
    return " no repo"
  end

  local git_status = vim.b[M.stbufnr()].gitsigns_status_dict

  local added = (git_status.added and git_status.added ~= 0) and ("  " .. git_status.added) or ""
  local changed = (git_status.changed and git_status.changed ~= 0) and ("  " .. git_status.changed) or ""
  local removed = (git_status.removed and git_status.removed ~= 0) and ("  " .. git_status.removed) or ""
  local branch_name = " " .. git_status.head

  return " " .. branch_name .. added .. changed .. removed .. " "
end

_G.diagnostics_color = function()
  if not rawget(vim, "lsp") then
    return "%#DiagnosticsText#󰞇 %*"
  end

  local err = #vim.diagnostic.get(M.stbufnr(), { severity = vim.diagnostic.severity.ERROR })
  local warn = #vim.diagnostic.get(M.stbufnr(), { severity = vim.diagnostic.severity.WARN })
  local info = #vim.diagnostic.get(M.stbufnr(), { severity = vim.diagnostic.severity.INFO })
  local hints = #vim.diagnostic.get(M.stbufnr(), { severity = vim.diagnostic.severity.HINT })

  local parts = {}
  if err > 0 then
    table.insert(parts, "%#DiagError# " .. err .. " %*")
  end
  if warn > 0 then
    table.insert(parts, "%#DiagWarn# " .. warn .. " %*")
  end
  if info > 0 then
    table.insert(parts, "%#DiagInfo#󰋼 " .. info .. " %*")
  end
  if hints > 0 then
    table.insert(parts, "%#DiagHint#󰛩 " .. hints .. " %*")
  end

  if #parts == 0 then
    return "%#DiagnosticsText#󰞇 %*"
  else
    return table.concat(parts, "")
  end
end

_G.lsp = function()
  if rawget(vim, "lsp") then
    for _, client in ipairs(vim.lsp.get_clients()) do
      if client.attached_buffers[M.stbufnr()] then
        return (vim.o.columns > 100 and "   LSP ~ " .. client.name .. " ") or "   LSP "
      end
    end
  end

  return ""
end

_G.HandleColumnGap = function()
  local col = vim.fn.col(".")
  return col > 9 and " " or " "
end

vim.opt.statusline = table.concat({
  "%{%v:lua.RecolorMode()%}",

  "%#Separator#█",
  "%#ModeText#",
  "%#Separator#██",

  "%#PathText#%{expand('%:p:h:t')}",
  "%#Separator#██",
  "%{%v:lua.diagnostics_color()%}",
  "%#Separator#",

  "%=",

  "%=",
  "%#Separator#",
  "%#FileType#%{v:lua.file()}",
  "%#Separator# ",

  "%#Separator#",
  "%#TotalLineText#%{v:lua.wpm_status()}",
  "%#Separator# ",

  "%#Separator#",
  "%#BranchName#%{v:lua.git()}",
  "%#Separator# ",

  "%#Separator#",
  "%#LSPColor#%{v:lua.lsp()}",
  "%#Separator#█",
  "%#BranchName#%{v:lua.HandleColumnGap()}",
  "%#ColumnText#%2c",

  "%#Separator2#",
  "%#Separator#██",
  "%#PercentageText#%p%%",
  "%#Separator#█",
  "%#Separator2#",
  "%#Separator#█",
  "%#TotalLineText#%L",
  "%#Separator#█",
})
