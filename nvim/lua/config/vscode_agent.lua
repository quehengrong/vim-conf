local M = {}

-- Invoke the active VS Code window's Codex commands, including remote documents.
-- Use the native context actions: they attach context without sending a prompt.
local function invoke(command)
  require('vscode').action(command, {
    callback = function(err)
      if err then
        vim.notify('Codex: ' .. tostring(err)
          .. '\nEnable the OpenAI Codex extension in this VS Code window.', vim.log.levels.WARN)
      end
    end,
  })
end

function M.toggle_panel()
  require('vscode').eval_async([[
    const [major, minor] = vscode.version.split('.').map(Number);
    // Match Codex's placement: VS Code >= 1.106 uses the secondary sidebar.
    const secondary = !vscode.env.appName.includes('Cursor') && (major > 1 || major === 1 && minor >= 106);
    await vscode.commands.executeCommand(secondary
      ? 'workbench.action.toggleAuxiliaryBar'
      : 'workbench.action.toggleSidebarVisibility');
    await vscode.commands.executeCommand('workbench.action.focusActiveEditorGroup');
  ]])
end

function M.setup()
  vim.keymap.set('x', '<leader>as', function()
    -- vscode-neovim transfers the live visual selection, including UTF-16 ranges.
    invoke('chatgpt.addToThread')
  end, { silent = true, desc = 'Codex: add selection to context' })
  vim.keymap.set('n', '<leader>af', function()
    invoke('chatgpt.addFileToThread')
  end, { silent = true, desc = 'Codex: add current file to context' })
  vim.keymap.set('n', '<leader>aa', function()
    M.toggle_panel()
  end, { silent = true, desc = 'Codex: toggle sidebar' })
end

return M
