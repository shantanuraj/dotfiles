-- Folio: warm paper and ink, with Zenbones' semantic highlights and typography.
local M = {}

local palettes = {
  light = { -- Linen
    bg = "#F3EFE5",
    fg = "#393632",
    strong = "#282723",
    muted = "#676157",
    punct = "#575349",
    string = "#535E49",
    number = "#73553D",
    copper = "#984423",
    line = "#EDE8DD",
    bar = "#EBE5D9",
    selection = "#C6D8D5",
    add = "#E3E9D8",
    delete = "#F4E2DC",
    rose = "#A43246",
    leaf = "#47613D",
    wood = "#815311",
    water = "#39617B",
    blossom = "#7D4D6A",
    sky = "#30655E",
    brights = { "#8E223A", "#35552D", "#764508", "#214F70", "#73365F", "#165450" },
  },
  dark = { -- Walnut
    bg = "#140F08",
    fg = "#D6CEC0",
    strong = "#EAE0D0",
    muted = "#A3988D",
    punct = "#B4A698",
    string = "#B7C0A4",
    number = "#C9AD91",
    copper = "#EC9E73",
    line = "#241F18",
    bar = "#1A160F",
    selection = "#384C4B",
    add = "#1F2415",
    delete = "#2F1A13",
    rose = "#E78985",
    leaf = "#A6BB8C",
    wood = "#D6AD66",
    water = "#8CB4CA",
    blossom = "#CAA0BB",
    sky = "#88BDB0",
    brights = { "#F39F9A", "#BBD09B", "#EAC37D", "#A6C9DD", "#DEB5D0", "#A0D3C7" },
  },
}

function M.apply()
  local lush = require("lush")
  local mode = vim.o.background
  local c = palettes[mode]
  local p = {}
  for _, key in ipairs({ "bg", "fg", "rose", "leaf", "wood", "water", "blossom", "sky" }) do
    p[key] = lush.hsluv(c[key])
  end
  p = require("zenbones.util").palette_extend(p, mode)
  local base = require("zenbones.specs").generate(p, mode, {
    italic_comments = true,
    italic_strings = true,
    colorize_diagnostic_underline_text = true,
  })

  -- Inherit font styles and links instead of redefining the Tree-sitter/LSP groups.
  ---@diagnostic disable: undefined-global
  -- stylua: ignore start
  local specs = lush.extends({ base }).with(function(injected)
    local sym = injected.sym
    return {
      -- Keep the original hex values for text and paper; HSLuv rounds channels.
      Normal          { fg = c.fg, bg = c.bg },
      Function        { fg = c.fg },
      Boolean         { base.Boolean, fg = c.fg },
      Comment         { base.Comment, fg = c.muted },
      Statement       { base.Statement, fg = c.strong },
      Identifier      { fg = c.fg },
      String          { base.String, fg = c.string },
      Constant        { base.Constant, fg = c.number },
      Number          { fg = c.number },
      Type            { fg = c.number },
      Delimiter       { fg = c.punct },
      Todo            { base.Todo, fg = c.copper },
      TodoBgTODO      { Todo }, -- todo-comments.nvim: emphasize the tag, not the whole comment
      TodoFgTODO      { Comment },
      DiagnosticDeprecated  { fg = c.muted, gui = "strikethrough" },
      DiagnosticUnnecessary { fg = c.muted, gui = "italic" },
      LspInlayHint    { fg = c.muted, bg = c.line, gui = "italic" },
      SpellBad        { gui = "undercurl", sp = c.rose },
      SpellCap        { gui = "undercurl", sp = c.wood },
      SpellLocal      { gui = "undercurl", sp = c.water },
      SpellRare       { gui = "undercurl", sp = c.blossom },
      sym "@markup.link.label" { fg = c.sky, gui = "underline" },
      sym "@markup.link.url"   { fg = c.muted, gui = "italic" },

      Cursor          { fg = c.bg, bg = c.copper },
      CursorLine      { bg = c.line },
      LineNr          { fg = c.muted },
      CursorLineNr    { fg = c.copper, gui = "bold" },
      Visual          { fg = c.strong, bg = c.selection },
      Search          { fg = c.strong, bg = c.selection },
      IncSearch       { fg = c.bg, bg = c.copper, gui = "bold" },
      MatchParen      { fg = c.strong, bg = c.selection, gui = "bold,underline" },
      NormalFloat     { fg = c.fg, bg = c.bar },
      Pmenu           { fg = c.fg, bg = c.bar },
      PmenuSel        { fg = c.strong, bg = c.selection, gui = "bold" },
      StatusLine      { fg = c.fg, bg = c.bar },
      StatusLineNC    { fg = c.muted, bg = c.bar },
      DiffAdd         { bg = c.add },
      DiffDelete      { bg = c.delete },
      DiffChange      { bg = c.line },
      DiffText        { fg = c.strong, bg = c.selection, gui = "bold" },
    }
  end)
  -- stylua: ignore end
  ---@diagnostic enable: undefined-global
  lush(specs, { force_clean = false })

  local black = mode == "light" and c.bar or c.line
  local ansi = { black, c.rose, c.leaf, c.wood, c.water, c.blossom, c.sky, c.fg, c.muted }
  vim.list_extend(ansi, c.brights)
  table.insert(ansi, c.strong)
  for i, color in ipairs(ansi) do
    vim.g["terminal_color_" .. (i - 1)] = color
  end
end

function M.lualine()
  local c = palettes[vim.o.background]
  local function sections(accent)
    return {
      a = { fg = accent, bg = c.bar, gui = "bold" },
      b = { fg = c.fg, bg = c.bar },
      c = { fg = c.muted, bg = c.bar },
    }
  end
  return {
    normal = sections(c.strong),
    insert = sections(c.leaf),
    visual = sections(c.blossom),
    command = sections(c.copper),
    replace = sections(c.rose),
    inactive = sections(c.muted),
  }
end

return M
