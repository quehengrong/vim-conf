#!/usr/bin/env python3
"""Validate the real local VS Code extension without changing the user's session."""
import argparse
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output', type=Path, required=True, help='Directory for test report and application log')
parser.add_argument('--suite', choices=['integration', 'codex-toggle', 'explorer-splits'], default='integration')
args = parser.parse_args()
output = args.output.expanduser().resolve()
output.mkdir(parents=True, exist_ok=True)
app = Path('/Applications/Visual Studio Code.app/Contents/MacOS/Code')
nvim = shutil.which('nvim')
extensions = sorted((Path.home() / '.vscode/extensions').glob('asvetliakov.vscode-neovim-*'))
lazygit_extensions = sorted((Path.home() / '.vscode/extensions').glob('chaitanyashahare.lazygit-*'))
if not app.exists() or not nvim or not extensions or not lazygit_extensions:
    raise SystemExit('Requires local macOS VS Code, Neovim, VSCode Neovim, and ChaitanyaShahare.lazygit.')
repo = Path(__file__).resolve().parents[2]
report = output / 'report.json'
report.unlink(missing_ok=True)
# A short path is required for macOS Unix-domain sockets.
with tempfile.TemporaryDirectory(prefix='nv-vsc-', dir='/tmp') as directory:
    root = Path(directory)
    (root / 'extension').mkdir()
    (root / 'extensions').mkdir()
    (root / 'user-data/User').mkdir(parents=True)
    (root / 'workspace').mkdir()
    (root / 'extension/package.json').write_text(json.dumps({
        'name': 'neovim-config-validation', 'publisher': 'local', 'version': '0.0.1',
        'engines': {'vscode': '*'}, 'main': './extension.js', 'activationEvents': ['onStartupFinished'],
    }))
    (root / 'extension/extension.js').write_text('exports.activate = () => {};\n')
    (root / 'extensions' / extensions[-1].name).symlink_to(extensions[-1], target_is_directory=True)
    (root / 'extensions' / lazygit_extensions[-1].name).symlink_to(lazygit_extensions[-1], target_is_directory=True)
    if args.suite == 'codex-toggle':
        for extension_id in ['openai.chatgpt', 'openai.codex-audio']:
            candidates = sorted((Path.home() / '.vscode/extensions').glob(extension_id + '-*'))
            if not candidates:
                raise SystemExit('Missing extension: ' + extension_id)
            (root / 'extensions' / candidates[-1].name).symlink_to(candidates[-1], target_is_directory=True)
    (root / 'user-data/User/settings.json').write_text(json.dumps({
        'vscode-neovim.neovimExecutablePaths.darwin': nvim,
        'vscode-neovim.neovimInitVimPaths.darwin': str(repo / 'nvim/init.lua'),
        'extensions.experimental.affinity': {'asvetliakov.vscode-neovim': 1, 'local.neovim-config-validation': 1},
        'workbench.startupEditor': 'none', 'security.workspace.trust.enabled': False,
        'telemetry.telemetryLevel': 'off', 'update.mode': 'none', 'extensions.autoUpdate': False,
    }))
    shutil.copy2(repo / 'nvim/vscode-keybindings.json', root / 'user-data/User/keybindings.json')
    for name in ['structure.c', 'structure.cpp']:
        shutil.copy2(repo / 'tests/neovim' / name, root / 'workspace' / name)
    subprocess.run(['git', 'init', '--quiet', str(root / 'workspace')], check=True)
    with socket.socket() as listener:
        listener.bind(('127.0.0.1', 0))
        debug_port = listener.getsockname()[1]
    command = [str(app), '--remote-debugging-port=' + str(debug_port), '--user-data-dir=' + str(root / 'user-data'),
               '--extensions-dir=' + str(root / 'extensions'),
               '--extensionDevelopmentPath=' + str(root / 'extension'),
               '--extensionTestsPath=' + str(repo / 'tests/neovim' / {'integration': 'vscode-integration.cjs', 'codex-toggle': 'codex-toggle.cjs', 'explorer-splits': 'explorer-splits.cjs'}[args.suite]),
               '--skip-welcome', '--skip-release-notes', '--disable-workspace-trust',
               '--new-window', str(root / 'workspace')]
    env = dict(os.environ, NEO_VSCODE_REPORT=str(report), NEO_VSCODE_DEBUG_PORT=str(debug_port))
    env.pop('ELECTRON_RUN_AS_NODE', None)
    with (output / 'launch.log').open('w') as log:
        result = subprocess.run(command, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=180)
    if args.suite == 'codex-toggle' and (root / 'user-data/logs').exists():
        shutil.copytree(root / 'user-data/logs', output / 'logs', dirs_exist_ok=True)
    if not report.exists():
        raise SystemExit('No test report produced; inspect ' + str(output / 'launch.log'))
    summary = json.loads(report.read_text())
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    if result.returncode or summary.get('error'):
        raise SystemExit(1)
