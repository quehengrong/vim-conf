-- A stable name lets the picker remember the light variant across restarts.
require('lazy').load({ plugins = { 'solarized.nvim' } })
vim.g.colors_name = nil
vim.o.background = 'light'
vim.cmd('highlight clear')
require('solarized').load()
vim.g.colors_name = 'solarized-light'
