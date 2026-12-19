-- Neovim reloads this file on :set background=light or dark.
vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then
  vim.cmd("syntax reset")
end
vim.g.colors_name = "folio"
require("user.folio").apply()
