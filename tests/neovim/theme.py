"""Install real themes in isolation and verify persisted selection after restart."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

repo = Path(__file__).resolve().parents[2]
data = Path(os.environ.get('XDG_DATA_HOME', Path.home() / '.local/share')) / 'nvim/lazy'
editor = shutil.which('nvim')
assert editor and (data / 'lazy.nvim').is_dir() and (data / 'catppuccin').is_dir()

with tempfile.TemporaryDirectory(prefix='neo-theme-test-') as directory:
    root = Path(directory)
    init = root / 'init.lua'
    init.write_text('''
vim.opt.rtp:prepend(vim.env.THEME_REPO .. '/nvim')
vim.opt.rtp:prepend(vim.env.THEME_DATA .. '/lazy.nvim')
require('lazy').setup({
  { dir = vim.env.THEME_DATA .. '/catppuccin', name = 'catppuccin', lazy = false,
    priority = 1200, config = function() require('config.theme').setup() end },
  { import = 'plugins.terminal.themes' },
}, {
  root = vim.env.THEME_ROOT .. '/plugins',
  lockfile = vim.env.THEME_ROOT .. '/lazy-lock.json',
  install = { missing = false }, checker = { enabled = false },
  change_detection = { enabled = false }, rocks = { enabled = false },
})
''')
    check = root / 'check.lua'
    check.write_text('''
local theme = require('config.theme')
assert(vim.fn.exists(':NeoThemeInstall') == 2)
local before = theme.selected()
local select = vim.ui.select
vim.ui.select = function(_, _, callback) callback(nil) end
theme.install()
vim.ui.select = select
assert(theme.selected() == before, 'Cancel changed the selected theme')
assert(theme.install('not-a-theme') == false)
for _, entry in ipairs(require('config.theme_catalog')) do
  local previous = vim.g.colors_name
  assert(theme.install(entry.id, { show = false }))
  assert(vim.wait(120000, function() return theme.installing == nil end, 30), 'Install timed out')
  assert(vim.g.colors_name and vim.g.colors_name ~= previous, 'Theme did not activate: ' .. entry.id)
  assert(theme.selected() == entry.scheme, 'Theme was not remembered: ' .. entry.id)
  if entry.background then assert(vim.o.background == entry.background, 'Incorrect theme background') end
  if entry.id == 'solarized-light' then
    assert(vim.api.nvim_get_hl(0, { name = 'Normal', link = false }).bg == 0xfdf6e3,
      'Solarized Light palette was not applied')
  end
  local plugin
  for _, item in ipairs(require('lazy').plugins()) do
    if item.name == entry.plugin then plugin = item end
  end
  local result = vim.system({ 'git', '-C', plugin.dir, 'rev-parse', 'HEAD' }, { text = true }):wait()
  assert(vim.trim(result.stdout) == entry.commit, 'Theme revision was not pinned')
end
local chosen = theme.selected()
local active = vim.g.colors_name
-- A failed installer must leave both preference and active theme intact.
local lazy, original = require('lazy'), require('lazy').install
local plugins = require('lazy').plugins
lazy.plugins = function() return {} end
lazy.install = function() error('simulated download failure') end
assert(theme.install('tokyonight', { show = false }) == false)
lazy.install, lazy.plugins = original, plugins
assert(theme.installing == nil and theme.selected() == chosen and vim.g.colors_name == active)
vim.fn.writefile({ vim.json.encode({ ok = true, selected = chosen, active = active,
  background = vim.o.background }) }, vim.env.THEME_ROOT .. '/result.json')
''')
    env = dict(os.environ, THEME_REPO=str(repo), THEME_DATA=str(data), THEME_ROOT=str(root),
               XDG_STATE_HOME=str(root / 'state'), XDG_CACHE_HOME=str(root / 'cache'))
    def run(command):
        result = subprocess.run([editor, '--headless', '-u', str(init), command, '+qa!'],
                                env=env, text=True, capture_output=True, timeout=540)
        assert result.returncode == 0, result.stderr
        assert 'E5113' not in result.stderr and 'stack traceback' not in result.stderr, result.stderr
    run('+luafile ' + str(check))
    report = json.loads((root / 'result.json').read_text())
    assert report['ok']
    env['THEME_EXPECTED'] = report['active']
    env['THEME_BACKGROUND'] = report['background']
    run('+lua assert(vim.g.colors_name == vim.env.THEME_EXPECTED, "Theme lost after restart"); '
        'assert(vim.o.background == vim.env.THEME_BACKGROUND, "Theme background lost after restart")')
    run('+lua Snacks = { picker = { colorschemes = function() '
        'local names = vim.fn.getcompletion("", "color"); '
        'for _, theme in ipairs(require("config.theme_catalog")) do '
        'assert(vim.tbl_contains(names, theme.scheme), "Installed theme missing from picker: " .. theme.id) '
        'end end } }; require("config.theme").pick()')
    print('PASS themes: catalogue downloads, pinned commits, activation, cancellation, failure and restart persistence')
