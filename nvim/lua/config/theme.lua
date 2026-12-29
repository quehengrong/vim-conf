local M = { default = 'catppuccin-mocha' }
local path = vim.fn.stdpath('state') .. '/theme.json'
local catalog = require('config.theme_catalog')

local function installed(theme)
  for _, plugin in ipairs(require('lazy').plugins()) do
    if plugin.name == theme.plugin then
      return vim.fn.isdirectory(plugin.dir .. '/colors') == 1
    end
  end
  return false
end

function M.install(name, opts)
  if not name or name == '' then
    return vim.ui.select(catalog, {
      prompt = 'Install a theme',
      format_item = function(theme)
        return theme.label .. ' (' .. theme.repo .. ')' .. (installed(theme) and ' [installed]' or '')
      end,
    }, function(theme) if theme then M.install(theme.id, opts) end end)
  end
  local entry
  for _, theme in ipairs(catalog) do if theme.id == name then entry = theme; break end end
  if not entry then
    vim.notify('Unknown theme: ' .. name .. '. Use :NeoThemeInstall to choose one.', vim.log.levels.WARN)
    return false
  end
  if M.installing then
    vim.notify('Theme installation is already running: ' .. M.installing, vim.log.levels.WARN)
    return false
  end
  local function activate()
    -- Newly cloned Lua modules may have been indexed as missing during startup.
    if vim.loader then vim.loader.reset() end
    local ok, err = pcall(require('lazy').load, { plugins = { entry.plugin } })
    if not ok then
      vim.notify('Cannot load theme plugin: ' .. tostring(err), vim.log.levels.ERROR)
      return false
    end
    if M.apply(entry.scheme, true) then
      vim.notify('Theme selected: ' .. entry.label)
      return true
    end
    return false
  end
  if installed(entry) then return activate() end

  M.installing = entry.id
  local event = vim.api.nvim_create_autocmd('User', {
    pattern = 'LazyInstall', once = true,
    callback = function()
      vim.schedule(function()
        M.installing = nil
        if installed(entry) then activate()
        else vim.notify('Theme installation failed. See :Lazy log for details.', vim.log.levels.ERROR) end
      end)
    end,
  })
  local ok, err = pcall(require('lazy').install, {
    plugins = { entry.plugin }, show = not opts or opts.show ~= false,
  })
  if not ok then
    vim.api.nvim_del_autocmd(event)
    M.installing = nil
    vim.notify('Cannot install theme: ' .. tostring(err), vim.log.levels.ERROR)
    return false
  end
  return true
end

function M.selected()
  if vim.fn.filereadable(path) == 1 then
    local ok, saved = pcall(function() return vim.json.decode(table.concat(vim.fn.readfile(path), '\n')) end)
    if ok and type(saved) == 'table' and type(saved.colorscheme) == 'string' then return saved.colorscheme end
  end
  return M.default
end

function M.apply(name, remember)
  local ok, err = pcall(vim.cmd.colorscheme, name)
  if not ok then
    vim.notify('Cannot load theme ' .. name .. ': ' .. tostring(err), vim.log.levels.WARN)
    return false
  end
  if remember then
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    vim.fn.writefile({ vim.json.encode({ colorscheme = name }) }, path)
  end
  return true
end

function M.pick()
  local plugins = {}
  for _, theme in ipairs(catalog) do
    if installed(theme) then plugins[#plugins + 1] = theme.plugin end
  end
  if #plugins > 0 then require('lazy').load({ plugins = plugins }) end
  return Snacks.picker.colorschemes({
    confirm = function(picker, item)
      -- Preserve Snacks' cancel/preview behavior; only confirm persists a theme.
      picker:close()
      if item then
        picker.preview.state.colorscheme = nil
        vim.schedule(function() M.apply(item.text, true) end)
      end
    end,
  })
end

function M.setup()
  local backgrounds = {}
  for _, theme in ipairs(catalog) do backgrounds[theme.scheme] = theme.background end
  vim.api.nvim_create_autocmd('ColorSchemePre', {
    group = vim.api.nvim_create_augroup('NeoThemeBackground', { clear = true }),
    callback = function(event)
      local background = backgrounds[event.match]
      if background and vim.o.background ~= background then
        -- Avoid reloading the old theme while its background option is changing.
        vim.g.colors_name = nil
        vim.o.background = background
      end
    end,
  })
  if not M.apply(M.selected(), false) then M.apply(M.default, false) end
  vim.api.nvim_create_user_command('NeoTheme', function(opts)
    if opts.args == '' then M.pick() else M.apply(opts.args, true) end
  end, { nargs = '?', complete = 'color', desc = 'Pick a theme or apply and remember one' })
  vim.api.nvim_create_user_command('NeoThemeInstall', function(opts) M.install(opts.args) end, {
    nargs = '?', desc = 'Download a theme, apply it and remember the selection',
    complete = function(prefix)
      local names = {}
      for _, theme in ipairs(catalog) do
        if theme.id:sub(1, #prefix) == prefix then names[#names + 1] = theme.id end
      end
      return names
    end,
  })
  vim.keymap.set('n', '<leader>ut', M.pick, { desc = 'Choose theme (preview and remember)' })
  vim.keymap.set('n', '<leader>uT', M.install, { desc = 'Download and choose a theme' })
end

return M
