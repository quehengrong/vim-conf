const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vscode = require('vscode');
const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

exports.run = async () => {
  const checks = [];
  let ws;
  const until = async (fn, message) => {
    for (let i = 0; i < 100; i++) { if (await fn()) return; await sleep(100); }
    throw new Error(message);
  };
  try {
    const root = vscode.workspace.workspaceFolders[0].uri.fsPath;
    const original = vscode.Uri.file(path.join(root, 'structure.c'));
    const selected = vscode.Uri.file(path.join(root, 'structure.cpp'));
    await vscode.window.showTextDocument(original);
    const targets = await (await fetch('http://127.0.0.1:' + process.env.NEO_VSCODE_DEBUG_PORT + '/json/list')).json();
    const target = targets.find(t => t.type === 'page' && t.url.includes('workbench'));
    ws = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((resolve, reject) => { ws.onopen = resolve; ws.onerror = reject; });
    let id = 0;
    const pending = new Map();
    ws.onmessage = event => {
      const data = JSON.parse(event.data);
      if (!pending.has(data.id)) return;
      const { resolve, reject } = pending.get(data.id); pending.delete(data.id);
      if (data.error) reject(new Error(JSON.stringify(data.error))); else resolve(data.result);
    };
    const cdp = (method, params) => new Promise((resolve, reject) => {
      const current = ++id; pending.set(current, { resolve, reject });
      ws.send(JSON.stringify({ id: current, method, params }));
    });
    const key = async (key, code, keycode, modifiers = 0) => {
      for (const type of ['keyDown', 'keyUp']) await cdp('Input.dispatchKeyEvent', { type, key, code, windowsVirtualKeyCode: keycode, modifiers });
      await sleep(250);
    };
    const focusFile = async () => {
      await vscode.window.showTextDocument(original);
      await vscode.commands.executeCommand('revealInExplorer', selected);
      await vscode.commands.executeCommand('workbench.action.focusSideBar');
      await sleep(400);
    };
    const rectangles = async () => (await cdp('Runtime.evaluate', {
      expression: `Array.from(document.querySelectorAll('.part.editor .editor-group-container')).map(e => {const r=e.getBoundingClientRect();return {x:r.x,y:r.y,width:r.width,height:r.height}})`, returnByValue: true,
    })).result.value;

    await focusFile();
    assert.equal(vscode.window.activeTextEditor.document.uri.toString(), original.toString());
    await key('v', 'KeyV', 86, 2);
    await until(() => vscode.window.tabGroups.all.length === 2 && vscode.window.activeTextEditor?.document.uri.toString() === selected.toString(), 'Ctrl+V opens selected Explorer file');
    let groups = await rectangles();
    assert.equal(groups.length, 2);
    assert.ok(Math.abs(groups[0].y - groups[1].y) < 3 && Math.abs(groups[0].x - groups[1].x) > 10);
    assert.equal(vscode.window.tabGroups.activeTabGroup.tabs.length, 1);
    checks.push('Ctrl+V opens the selected file to the right, not the previously active file');
    checks.push('New group has only the selected file, without a duplicate active-file tab');

    await vscode.commands.executeCommand('workbench.action.joinAllGroups');
    await focusFile();
    await key('s', 'KeyS', 83, 2);
    await until(() => vscode.window.tabGroups.all.length === 2 && vscode.window.activeTextEditor?.document.uri.toString() === selected.toString(), 'Ctrl+S opens selected Explorer file');
    groups = await rectangles();
    assert.ok(Math.abs(groups[0].x - groups[1].x) < 3 && Math.abs(groups[0].y - groups[1].y) > 10);
    assert.equal(vscode.window.tabGroups.activeTabGroup.tabs.length, 1);
    checks.push('Ctrl+S opens the selected Explorer file below');

    await vscode.commands.executeCommand('revealInExplorer', selected);
    await vscode.commands.executeCommand('workbench.action.focusSideBar');
    const renaming = vscode.commands.executeCommand('renameFile');
    await sleep(300);
    const input = await cdp('Runtime.evaluate', { expression: "document.activeElement?.tagName === 'INPUT'", returnByValue: true });
    assert.ok(input.result.value, 'Rename input is focused');
    await key('v', 'KeyV', 86, 2);
    await key('s', 'KeyS', 83, 2);
    assert.equal(vscode.window.tabGroups.all.length, 2);
    await key('Escape', 'Escape', 27);
    await renaming;
    checks.push('Rename input does not trigger Explorer split bindings');

    fs.writeFileSync(process.env.NEO_VSCODE_REPORT, JSON.stringify({ passed: checks.length, checks }, null, 2));
    console.log('PASS Explorer splits: ' + checks.length + ' checks');
  } catch (error) {
    fs.writeFileSync(process.env.NEO_VSCODE_REPORT, JSON.stringify({ passed: checks.length, checks, error: error.stack }, null, 2));
    throw error;
  } finally { ws?.close(); }
};
