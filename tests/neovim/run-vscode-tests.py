#!/usr/bin/env python3
"""Validate the real local VS Code extension without changing the user's session."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--output', type=Path, required=True, help='Directory for test report and application log')
args = parser.parse_args()
output = args.output.expanduser().resolve()
output.mkdir(parents=True, exist_ok=True)
app = Path('/Applications/Visual Studio Code.app/Contents/MacOS/Code')
nvim = shutil.which('nvim')
extensions = sorted((Path.home() / '.vscode/extensions').glob('asvetliakov.vscode-neovim-*'))
if not app.exists() or not nvim or not extensions:
    raise SystemExit('Requires local macOS VS Code, Neovim, and VSCode Neovim.')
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
    (root / 'user-data/User/settings.json').write_text(json.dumps({
        'vscode-neovim.neovimExecutablePaths.darwin': nvim,
        'vscode-neovim.neovimInitVimPaths.darwin': str(repo / 'nvim/init.lua'),
        'extensions.experimental.affinity': {'asvetliakov.vscode-neovim': 1, 'local.neovim-config-validation': 1},
        'workbench.startupEditor': 'none', 'security.workspace.trust.enabled': False,
        'telemetry.telemetryLevel': 'off', 'update.mode': 'none', 'extensions.autoUpdate': False,
    }))
    for name in ['structure.c', 'structure.cpp']:
        shutil.copy2(repo / 'tests/neovim' / name, root / 'workspace' / name)
    subprocess.run(['git', 'init', '--quiet', str(root / 'workspace')], check=True)
    command = [str(app), '--user-data-dir=' + str(root / 'user-data'),
               '--extensions-dir=' + str(root / 'extensions'),
               '--extensionDevelopmentPath=' + str(root / 'extension'),
               '--extensionTestsPath=' + str(repo / 'tests/neovim/vscode-integration.cjs'),
               '--skip-welcome', '--skip-release-notes', '--disable-workspace-trust',
               '--new-window', str(root / 'workspace')]
    env = dict(os.environ, NEO_VSCODE_REPORT=str(report))
    env.pop('ELECTRON_RUN_AS_NODE', None)
    with (output / 'launch.log').open('w') as log:
        result = subprocess.run(command, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=180)
    if not report.exists():
        raise SystemExit('No test report produced; inspect ' + str(output / 'launch.log'))
    summary = json.loads(report.read_text())
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    if result.returncode or summary.get('error'):
        raise SystemExit(1)
