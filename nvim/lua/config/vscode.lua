local M = {}
-- VS Code owns insert mode, rendering, clipboard, language services and windows.
local commands = {
  ['<leader>ff'] = 'workbench.action.quickOpen',
  ['<leader>fg'] = 'workbench.action.findInFiles',
  ['g/'] = 'workbench.action.findInFiles',
  ['<leader>fb'] = 'workbench.action.showAllEditors',
  ['<leader>fr'] = 'workbench.action.openRecent',
  ['<leader>e'] = 'workbench.view.explorer',
  ['<leader>:'] = 'workbench.action.showCommands',
  ['<leader>?'] = 'workbench.action.openGlobalKeybindings',
  ['<leader>bd'] = 'workbench.action.closeActiveEditor',
  ['<leader>tt'] = 'workbench.action.terminal.toggleTerminal',
  gd = 'editor.action.revealDefinition',
  gD = 'editor.action.revealDeclaration',
  gy = 'editor.action.goToTypeDefinition',
  gI = 'editor.action.goToImplementation',
  gr = 'editor.action.goToReferences',
  gA = 'editor.action.goToReferences',
  K = 'editor.action.showHover', gh = 'editor.action.showHover',
  ['<leader>cr'] = 'editor.action.rename', cd = 'editor.action.rename',
  ['<leader>ca'] = 'editor.action.quickFix', ['g.'] = 'editor.action.quickFix',
  ['<leader>='] = 'editor.action.formatDocument',
  ['[d'] = 'editor.action.marker.prevInFiles', [']d'] = 'editor.action.marker.nextInFiles',
  ['<leader>xx'] = 'workbench.actions.view.problems',
  gs = 'workbench.action.gotoSymbol', gS = 'workbench.action.showAllSymbols',
  ['<leader>co'] = 'outline.focus',
  ['<leader>wv'] = 'workbench.action.splitEditorRight',
  ['<leader>ws'] = 'workbench.action.splitEditorDown',
  ['<leader>wh'] = 'workbench.action.focusLeftGroup',
  ['<leader>wj'] = 'workbench.action.focusBelowGroup',
  ['<leader>wk'] = 'workbench.action.focusAboveGroup',
  ['<leader>wl'] = 'workbench.action.focusRightGroup',
  ['<leader>gg'] = 'lazygit.openLazygit',
  ['[c'] = 'workbench.action.editor.previousChange',
  [']c'] = 'workbench.action.editor.nextChange',
  ['<leader>gd'] = 'git.viewChanges',
  ['<leader>gD'] = 'git.viewStagedChanges',
  ['<leader>gh'] = 'timeline.focus',
  ['<leader>gl'] = 'workbench.scm.history.focus',
}
M.commands = commands
for key, command in pairs(commands) do
  vim.keymap.set('n', key, function() require('vscode').action(command) end, { silent = true, desc = command })
end
for _, key in ipairs({ '<leader>ca', 'g.' }) do
  vim.keymap.set('x', key, function() require('vscode').action('editor.action.quickFix') end, { silent = true, desc = 'Code actions' })
end
vim.keymap.set('x', '<leader>=', function()
  require('vscode').action('editor.action.formatSelection')
end, { silent = true, desc = 'Format selection' })
require('config.vscode_agent').setup()

-- Native definition navigation records origin and target in VS Code history.
-- Visual/operator motions must finish inside Neovim instead.
function M.jump(origin, target)
  local function position(p)
    local line = vim.api.nvim_buf_get_lines(0, p[1] - 1, p[1], false)[1] or ''
    return { p[1] - 1, vim.str_utfindex(line, 'utf-16', p[2], false) }
  end
  require('vscode').eval_async([[
    const editor = vscode.window.activeTextEditor;
    if (!editor) return;
    const origin = new vscode.Position(...args.origin);
    const target = new vscode.Position(...args.target);
    await vscode.commands.executeCommand('editor.action.goToLocations',
      editor.document.uri, origin,
      [new vscode.Location(editor.document.uri, new vscode.Range(target, target))], 'goto');
  ]], { args = { origin = position(origin), target = position(target) } })
end
return M
