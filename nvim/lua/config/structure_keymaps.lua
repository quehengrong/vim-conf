local M = {}
function M.setup()
  local structure = require('config.structure')
  local function install(buf)
    for key, object in pairs({ af = 'function.outer', ['if'] = 'function.inner', ac = 'class.outer', ic = 'class.inner', aa = 'parameter.outer', ia = 'parameter.inner' }) do
      vim.keymap.set({ 'x', 'o' }, key, function() structure.select(object) end, { buffer = buf, desc = 'Select ' .. object })
    end
    for key, spec in pairs({
      [']m'] = { 'function', false, true }, ['[m'] = { 'function', false, false },
      [']M'] = { 'function', true, true }, ['[M'] = { 'function', true, false },
      [']]'] = { 'class', false, true }, ['[['] = { 'class', false, false },
      [']['] = { 'class', true, true }, ['[]'] = { 'class', true, false },
    }) do
      vim.keymap.set({ 'n', 'x', 'o' }, key, function() structure.move(unpack(spec)) end, { buffer = buf, desc = 'Move to ' .. spec[1] })
    end
  end
  install(nil)
  local group = vim.api.nvim_create_augroup('NeoStructureMappings', { clear = true })
  vim.api.nvim_create_autocmd('FileType', { group = group, callback = function(ev)
    -- Python and other stock ftplugins install competing buffer-local motions.
    vim.schedule(function()
      if vim.api.nvim_buf_is_valid(ev.buf) then install(ev.buf) end
    end)
  end })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype ~= '' then install(buf) end
  end
end
return M
