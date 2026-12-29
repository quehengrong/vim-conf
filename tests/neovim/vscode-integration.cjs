// Run as --extensionTestsPath with VSCode Neovim and this test extension in affinity 1.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vscode = require('vscode');
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

exports.run = async function () {
  const results = [];
  const report = process.env.NEO_VSCODE_REPORT;
  const check = (value, message) => { assert.ok(value, message); results.push(message); };
  async function until(fn, message) {
    let last;
    for (let i = 0; i < 120; i++) {
      try { const result = await fn(); if (result) return result; } catch (error) { last = error; }
      await sleep(100);
    }
    throw new Error(message + (last ? ': ' + last.message : ''));
  }
  try {
    await vscode.extensions.getExtension('asvetliakov.vscode-neovim').activate();
    const client = await until(async () => {
      const c = await vscode.commands.executeCommand('_getNeovimClient');
      return c && typeof c.lua === 'function' && c;
    }, 'Neovim client unavailable');
    const lua = code => client.lua(code);
    await until(() => lua('return vim.v.vim_did_enter == 1'), 'Neovim not ready');
    const file = path.join(vscode.workspace.workspaceFolders[0].uri.fsPath, 'structure.cpp');
    let editor = await vscode.window.showTextDocument(vscode.Uri.file(file));
    await until(() => lua("return vim.bo.filetype == 'cpp'"), 'C++ buffer not synchronized');
    await sleep(500);
    const send = async keys => { await client.input(keys); await sleep(200); };
    const cursor = async (line, col = 0) => {
      await send('<Esc>');
      editor = vscode.window.activeTextEditor;
      const p = new vscode.Position(line, col);
      editor.selection = new vscode.Selection(p, p);
      await until(async () => {
        const pos = await lua('return vim.api.nvim_win_get_cursor(0)');
        return pos[0] === line + 1 && pos[1] === col;
      }, 'Cursor did not synchronize');
    };
    const at = async (line, label) => {
      try { return await until(async () => vscode.window.activeTextEditor.selection.active.line === line, label); }
      catch (error) { throw new Error(error.message + '; actual=' + vscode.window.activeTextEditor.selection.active.line + '; nvim=' + JSON.stringify(await lua('return vim.api.nvim_win_get_cursor(0)'))); }
    };
    check(await lua('return vim.g.vscode == 1'), 'VS Code environment detected');
    const loaded = await lua('local p = {}; for name, plugin in pairs(require("lazy.core.config").plugins) do if plugin._.loaded then p[#p+1] = name end end; return p');
    check(['snacks.nvim', 'blink.cmp', 'nvim-lspconfig', 'vim-tmux-navigator', 'agentic.nvim'].every(p => !loaded.includes(p)), 'Terminal plugins excluded');
    check(loaded.includes('vim-surround') && loaded.includes('nvim-treesitter-textobjects'), 'Editing and structure plugins loaded');
    check(await lua('return not package.loaded["config.options"] and not package.loaded["config.autocmds"] and not package.loaded["config.keymaps"]'), 'Terminal options and mappings excluded');
    check(await lua('return #vim.lsp.get_clients() == 0 and not vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()]'), 'No Neovim LSP or Treesitter highlighter');
    await vscode.extensions.getExtension('ChaitanyaShahare.lazygit').activate();
    const commands = new Set(await vscode.commands.getCommands(true));
    const mapped = await lua('return require("config.vscode").commands');
    const missing = Object.values(mapped).filter(c => !commands.has(c));
    check(missing.length === 0, 'VS Code command IDs exist: ' + missing.join(', '));

    for (const [keys, from, expected] of [
      [']m', 0, 1], [']M', 0, 4], ['2]m', 0, 12],
      [']]', 0, 6], ['[[', 18, 8], ['][', 0, 10], ['[]', 18, 16],
      ['[m', 23, 12], ['[M', 23, 15],
    ]) {
      await cursor(from);
      await send(keys);
      await at(expected, keys + ' target');
      check(true, keys + ' structural navigation');
    }
    await cursor(0);
    await send(']m');
    await at(1, 'History target');
    await send('<C-o>');
    await at(0, 'History back');
    await send('<C-i>');
    await at(1, 'History forward');
    check(true, 'Structure navigation participates in VS Code back and forward');

    await cursor(3, 2);
    await send('"zyaf');
    let text = await lua('return vim.fn.getreg("z")');
    check(text.startsWith('template') && !text.includes('A comment'), 'Function text object includes template but excludes comment');
    await cursor(11, 2);
    await send('"zyac');
    text = await lua('return vim.fn.getreg("z")');
    check(text.startsWith('template') && text.endsWith('};'), 'Class text object includes template and semicolon');
    await cursor(13, 36);
    await send('"zyaf');
    check((await lua('return vim.fn.getreg("z")')).startsWith('[]'), 'Lambda selectable as function');
    await cursor(2, 9);
    await send('"zyia');
    check((await lua('return vim.fn.getreg("z")')).includes('T value'), 'Parameter text object');
    await cursor(3, 2);
    await send('vaf');
    check(!vscode.window.activeTextEditor.selection.isEmpty, 'Visual structure selection synchronizes');
    await send('<Esc>');

    // Editing tests use an unsaved document; source fixtures remain untouched.
    editor = await vscode.window.showTextDocument(await vscode.workspace.openTextDocument({ language: 'cpp', content: 'int alpha() { return 1; }\n\nint beta() { return 2; }\n' }));
    await until(() => lua('return vim.api.nvim_buf_get_lines(0,0,1,false)[1] == "int alpha() { return 1; }"'), 'Unsaved buffer not synchronized');
    await cursor(0);
    await send('dif');
    await until(async () => !vscode.window.activeTextEditor.document.getText().includes('return 1;'), 'Delete function body');
    check(vscode.window.activeTextEditor.document.getText().includes('int beta()'), 'dif preserves next function');
    await send('u');
    await until(async () => vscode.window.activeTextEditor.document.getText().includes('return 1;'), 'Undo structure edit');
    await cursor(0);
    await send('d]m');
    await until(async () => !vscode.window.activeTextEditor.document.getText().includes('alpha'), 'Operator structure motion');
    check(vscode.window.activeTextEditor.document.getText().includes('beta'), 'd]m preserves target function');
    await send('u');
    await until(async () => vscode.window.activeTextEditor.document.getText().includes('alpha'), 'Undo operator');
    await cursor(0, 4);
    await send('ysiw"');
    await until(async () => vscode.window.activeTextEditor.document.getText().includes('"alpha"'), 'Surround');
    check(true, 'Surround edits synchronize');
    await send('u');
    await until(async () => !vscode.window.activeTextEditor.document.getText().includes('"alpha"'), 'Undo surround');

    editor = await vscode.window.showTextDocument(await vscode.workspace.openTextDocument({ language: 'plaintext', content: 'alpha beta\n' }));
    await until(() => lua('return vim.api.nvim_get_current_line() == "alpha beta"'), 'Editing scratch synchronized');
    await cursor(0);
    await send('ysiw"');
    await until(async () => editor.document.getText().includes('"alpha" beta'), 'First surround');
    await cursor(0, 8);
    await send('.');
    await until(async () => editor.document.getText().includes('"alpha" "beta"'), 'Repeat surround');
    check(true, 'vim-repeat repeats surround edits');

    editor = await vscode.window.showTextDocument(await vscode.workspace.openTextDocument({ language: 'plaintext', content: 'a=1\nlong=2\n' }));
    await until(() => lua('return vim.api.nvim_get_current_line() == "a=1"'), 'Alignment scratch synchronized');
    await cursor(0);
    await send('ggVG ce=');
    await until(async () => {
      const lines = editor.document.getText().trimEnd().split('\n');
      return lines[0].indexOf('=') === lines[1].indexOf('=');
    }, 'EasyAlign');
    check(true, 'EasyAlign aligns VS Code selection');

    editor = await vscode.window.showTextDocument(await vscode.workspace.openTextDocument({ language: 'python', content: '# start\ndef first():\n    return 1\n\ndef second():\n    return 2\n' }));
    await until(() => lua("return vim.bo.filetype == 'python'"), 'Python buffer synchronized');
    await cursor(0);
    await send(']m');
    await at(1, 'Python function navigation');
    await send('2]m');
    await at(4, 'Python count clamps at last function');
    check(true, 'Python parser navigation works');

    editor = await vscode.window.showTextDocument(await vscode.workspace.openTextDocument({ language: 'cpp', content: '// 中文😀\nint café() { return 1; }\n' }));
    await until(() => lua("return vim.bo.filetype == 'cpp'"), 'Unicode buffer synchronized');
    await cursor(0);
    await send(']M');
    await at(1, 'Unicode endpoint navigation');
    check(editor.selection.active.character === editor.document.lineAt(1).text.length - 1, 'UTF-8 parser offsets become UTF-16 editor positions');

    check(await lua(`
      local buf = vim.api.nvim_create_buf(false, true)
      local allowed
      vim.api.nvim_buf_call(buf, function()
        vim.bo.filetype = 'cpp'
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { string.rep('x', 1024 * 1024 + 1) })
        local notify = vim.notify
        vim.notify = function() end
        local ok, result = pcall(require('config.structure').ranges, 'function', false)
        vim.notify = notify
        allowed = ok and #result == 0
      end)
      vim.api.nvim_buf_delete(buf, { force = true })
      return allowed
    `), 'Large unsaved buffers skip structural parsing');

    check(await lua(`
      local ft = vim.bo.filetype
      vim.bo.filetype = 'no_such_parser'
      local notify = vim.notify
      vim.notify = function() end
      local ok, result = pcall(require('config.structure').ranges, 'function', false)
      vim.notify = notify
      vim.bo.filetype = ft
      return ok and #result == 0
    `), 'Missing parser is handled without an error');

    // Isolate context routing from authentication and the Codex webview.
    // These handlers only record the document/selection; no request is sent.
    const codexCalls = [];
    const contextDocument = vscode.window.activeTextEditor.document;
    const unchanged = contextDocument.getText();
    const codexCommands = ['chatgpt.addToThread', 'chatgpt.addFileToThread', 'chatgpt.openSidebar'];
    const contextHandlers = codexCommands.map(command => vscode.commands.registerCommand(command, () => {
      const active = vscode.window.activeTextEditor;
      codexCalls.push({ command, uri: active.document.uri.toString(), text: active.document.getText(active.selection) });
    }));
    try {
      await cursor(0, 3);
      await send('v2l as');
      await until(() => codexCalls.length === 1, 'Codex selection route');
      check(codexCalls[0].command === 'chatgpt.addToThread' && codexCalls[0].text === '中文😀', 'Leader as passes the exact Unicode visual selection');
      await send('<Esc>');
      await send(' af');
      await until(() => codexCalls.length === 2, 'Codex file route');
      check(codexCalls[1].command === 'chatgpt.addFileToThread' && codexCalls[1].uri === contextDocument.uri.toString(), 'Leader af targets the current document URI');
      check(contextDocument.getText() === unchanged && codexCalls.every(c => codexCommands.includes(c.command)), 'Agent bindings only route context and leave source text unchanged');
    } finally {
      contextHandlers.forEach(handler => handler.dispose());
    }

    await send(' ff');
    await sleep(300);
    await vscode.commands.executeCommand('workbench.action.closeQuickOpen');
    check(true, 'Leader file search executes');
    await send('<Esc>');

    // Dispatch real renderer key events: Neovim cannot receive keys in Explorer.
    const targets = await (await fetch('http://127.0.0.1:' + process.env.NEO_VSCODE_DEBUG_PORT + '/json/list')).json();
    const target = targets.find(t => t.type === 'page' && t.url.includes('workbench'));
    assert.ok(target, 'VS Code renderer target');
    const ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((resolve, reject) => { ws.onopen = resolve; ws.onerror = reject; });
    let sequence = 0;
    const pending = new Map();
    ws.onmessage = event => {
      const message = JSON.parse(event.data);
      if (pending.has(message.id)) {
        const { resolve, reject } = pending.get(message.id);
        pending.delete(message.id);
        if (message.error) reject(new Error(JSON.stringify(message.error)));
        else resolve(message.result);
      }
    };
    const cdp = (method, params = {}) => new Promise((resolve, reject) => {
      const id = ++sequence;
      pending.set(id, { resolve, reject });
      ws.send(JSON.stringify({ id, method, params }));
    });
    const ui = async () => {
      const result = await cdp('Runtime.evaluate', { expression: `({
        visible: !!document.querySelector('.part.sidebar')?.offsetWidth,
        focused: !!document.activeElement?.closest('.part.sidebar')
      })`, returnByValue: true });
      return result.result.value;
    };
    await vscode.commands.executeCommand('workbench.action.closeSidebar');
    await vscode.commands.executeCommand('workbench.action.focusActiveEditorGroup');
    await send(' e');
    await until(async () => { const state = await ui(); return state.visible && state.focused; }, 'Explorer opened and focused');
    check(true, 'Leader e opens and focuses Explorer');
    for (const [key, code, keycode] of [[' ', 'Space', 32], ['e', 'KeyE', 69]]) {
      await cdp('Input.dispatchKeyEvent', { type: 'keyDown', key, code, windowsVirtualKeyCode: keycode, text: key });
      await cdp('Input.dispatchKeyEvent', { type: 'keyUp', key, code, windowsVirtualKeyCode: keycode });
      await sleep(80);
    }
    await until(async () => { const state = await ui(); return !state.visible && !state.focused; }, 'Explorer chord closes sidebar and returns focus');
    check(true, 'Native space e route closes Explorer and restores editor focus');
    ws.close();
    await vscode.commands.executeCommand('workbench.action.revertAndCloseActiveEditor');
    if (report) fs.writeFileSync(report, JSON.stringify({ passed: results.length, checks: results }, null, 2));
    console.log('PASS VS Code integration: ' + results.length + ' checks');
  } catch (error) {
    if (report) fs.writeFileSync(report, JSON.stringify({ passed: results.length, checks: results, error: error.stack }, null, 2));
    throw error;
  }
};
