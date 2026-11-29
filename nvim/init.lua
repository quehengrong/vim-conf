vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
if not vim.g.vscode then require('config.options') end
require('config.lazy')
if vim.g.vscode then
  require('config.vscode')
else
  require('config.autocmds')
  require('config.keymaps')
end
