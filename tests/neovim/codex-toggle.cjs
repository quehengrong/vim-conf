const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vscode = require('vscode');
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

exports.run = async () => {
  const checks = [];
  let ws;
  let probe;
  const report = () => fs.writeFileSync(process.env.NEO_VSCODE_REPORT, JSON.stringify({ passed: checks.length, checks }, null, 2));
  const until = async (fn, label) => {
    for (let i = 0; i < 150; i++) { try { if (await fn()) return; } catch {} await sleep(100); }
    throw new Error(label);
  };
  try {
    await vscode.extensions.getExtension('asvetliakov.vscode-neovim').activate();
    await vscode.extensions.getExtension('openai.chatgpt').activate();
    const client = await vscode.commands.executeCommand('_getNeovimClient');
    const file = path.join(vscode.workspace.workspaceFolders[0].uri.fsPath, 'structure.cpp');
    await vscode.window.showTextDocument(vscode.Uri.file(file));
    await until(async () => await client.lua("return vim.bo.filetype == 'cpp'"), 'Editor synchronized');
    const targets = await (await fetch('http://127.0.0.1:' + process.env.NEO_VSCODE_DEBUG_PORT + '/json/list')).json();
    const target = targets.find(t => t.type === 'page' && t.url.includes('workbench'));
    ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((resolve, reject) => { ws.onopen = resolve; ws.onerror = reject; });
    const pending = new Map();
    let id = 0;
    ws.onmessage = event => {
      const data = JSON.parse(event.data);
      if (!pending.has(data.id)) return;
      const { resolve, reject } = pending.get(data.id);
      pending.delete(data.id);
      if (data.error) reject(new Error(JSON.stringify(data.error))); else resolve(data.result);
    };
    const cdp = (method, params) => new Promise((resolve, reject) => {
      const current = ++id; pending.set(current, { resolve, reject });
      ws.send(JSON.stringify({ id: current, method, params }));
    });
    const state = async () => (await cdp('Runtime.evaluate', { expression: `({
      auxiliary: !!document.querySelector('.part.auxiliarybar')?.offsetWidth,
      primary: !!document.querySelector('.part.sidebar')?.offsetWidth,
      codex: document.querySelector('.part.auxiliarybar')?.textContent.includes('Codex'),
      editorFocus: !!document.activeElement?.closest('.part.editor'),
      terminalFocus: !!document.activeElement?.closest('.terminal-wrapper'),
      auxiliaryTitle: document.querySelector('.part.auxiliarybar .title')?.textContent,
      activeTag: document.activeElement?.tagName
    })`, returnByValue: true })).result.value;
    probe = state;
    const hotkey = async () => {
      for (const type of ['keyDown', 'keyUp']) await cdp('Input.dispatchKeyEvent', { type, key: 'A', code: 'KeyA', windowsVirtualKeyCode: 65, modifiers: 12 });
      await sleep(300);
    };
    await vscode.commands.executeCommand('workbench.action.closeAuxiliaryBar');
    await vscode.commands.executeCommand('workbench.view.explorer');
    await vscode.commands.executeCommand('workbench.action.toggleKeybindingsLog');
    await hotkey();
    await until(async () => { const s = await state(); return s.auxiliary && s.codex; }, 'Global key opens real Codex from Explorer');
    checks.push('Global key opens real Codex from Explorer');
    await hotkey();
    await until(async () => !(await state()).auxiliary, 'Global key closes focused Codex');
    checks.push('Global key closes focused Codex');
    assert.ok((await state()).primary);
    checks.push('Closing Codex preserves Explorer');

    await vscode.commands.executeCommand('workbench.action.focusActiveEditorGroup');
    await client.input(' aa');
    await until(async () => (await state()).auxiliary, 'Leader aa opens Codex sidebar');
    await until(async () => (await state()).editorFocus, 'Leader aa preserves editor focus');
    await client.input(' aa');
    await until(async () => !(await state()).auxiliary, 'Repeated Leader aa closes Codex');
    checks.push('Repeated Leader aa opens and closes the Codex sidebar');

    const terminal = vscode.window.createTerminal({ name: 'Codex toggle test', shellPath: '/bin/sh' });
    terminal.show();
    await sleep(1200);
    await hotkey();
    await until(async () => { const s = await state(); return s.auxiliary && s.codex; }, 'Global key opens Codex from terminal');
    checks.push('Global key opens Codex from terminal');
    await hotkey();
    await until(async () => !(await state()).auxiliary, 'Global key closes Codex again');
    terminal.dispose();

    await vscode.commands.executeCommand('workbench.action.focusActiveEditorGroup');
    await vscode.commands.executeCommand('actions.find');
    await hotkey();
    await until(async () => (await state()).auxiliary, 'Global key works from input widget');
    await hotkey();
    await until(async () => !(await state()).auxiliary, 'Global key closes Codex from input workflow');
    checks.push('Global key works with an input widget focused');
    await vscode.commands.executeCommand('closeFindWidget');
    report();
    console.log('PASS real Codex panel toggle: ' + checks.length + ' checks');
  } catch (error) {
    fs.writeFileSync(process.env.NEO_VSCODE_REPORT, JSON.stringify({ passed: checks.length, checks, error: error.stack, state: probe && await probe() }, null, 2));
    throw error;
  } finally { ws?.close(); }
};
