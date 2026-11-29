# VS Code 接入与配置维护

VSCode Neovim 使用同一个 `nvim/init.lua` 入口。`vim.g.vscode` 为真时加载编辑插件、结构解析和 VS Code 命令映射；终端继续使用完整插件、主题、LSP、补全和本机 `local.lua`。

## 启用

本机已安装 `asvetliakov.vscode-neovim`，`vscodevim.vim` 保持禁用。VS Code 用户设置中的接入字段为：

```json
"vscode-neovim.neovimExecutablePaths.darwin": "/opt/homebrew/bin/nvim",
"vscode-neovim.neovimInitVimPaths.darwin": "/Users/hque/.config/nvim/init.lua"
```

在已有 VS Code 窗口执行 `Developer: Reload Window`，或 `Neovim: Restart Extension`，加载新配置。

原有 `vim.*` 设置、Textobjects 的 Vim 模式设置和所有用户自定义快捷键已清除。用户 `keybindings.json` 为 `[]`，原有字体、代理、主题、建议菜单等其他设置保留。不会从旧 VSCodeVim 设置迁移 `jj`、`L` 等映射；今后如需这些映射，直接维护 Lua rc。

## 配置入口

| 文件 | 用途 |
| --- | --- |
| `nvim/init.lua` | 选择 VS Code 或终端环境 |
| `nvim/lua/config/vscode.lua` | VS Code 命令映射，以及结构跳转与导航历史的连接 |
| `nvim/lua/config/structure_keymaps.lua` | 两种环境共用的结构跳转和文本对象按键 |
| `nvim/lua/config/structure.lua` | 结构识别、C/C++ 模板与 Lambda 处理、大文件限制 |
| `nvim/lua/config/treesitter.lua` | 共用 parser 和 textobjects 配置，终端单独启用高亮 |
| `nvim/lua/plugins/shared.lua` | Surround、Repeat、EasyAlign |
| `nvim/lua/plugins/vscode.lua` | VS Code 中启用的结构解析插件 |
| `nvim/lua/plugins/terminal/` | 完整终端插件集合 |
| `nvim/lazy-lock.json` | 终端插件锁 |
| `nvim/vscode-lock.json` | VS Code 插件锁，复用同一组已安装插件提交 |

不要直接导入 `plugins` 根目录。插件管理器显式导入共用集合和带环境条件的集合，避免把终端 UI 带入 VS Code。启动时不自动下载缺失插件或 parser。

## 保留的编辑操作

保留 Vim 的移动、操作符、寄存器、宏、搜索替换和点重复，以及 `ys/cs/ds`、`空格 ce`。VS Code 中不加载 Neovim LSP、Blink、自动配对、Snacks UI、状态栏、主题、Agentic 或 tmux 导航。

| 按键 | 用途 |
| --- | --- |
| `[[` / `]]` | 上一个或下一个类、结构体起点 |
| `[]` / `][` | 上一个或下一个类、结构体终点 |
| `[m` / `]m` | 上一个或下一个函数起点 |
| `[M` / `]M` | 上一个或下一个函数终点 |
| `2]m` | 计数跳转 |
| `af` / `if` | 函数整体或内部 |
| `ac` / `ic` | 类整体或内部 |
| `aa` / `ia` | 参数整体或内部 |

C/C++ 的模板、嵌套类、联合体和 Lambda 使用已有自定义识别。其他语言使用各自 parser 和 textobjects query。普通模式结构跳转调用 VS Code 原生位置导航，参与前进与后退历史；可视模式与操作符等待模式在 Neovim 中完成，以支持 `vaf`、`dif`、`d]m`。

超过 1 MiB 或 20000 行的缓冲区跳过结构解析；缺少 parser 时提示显式安装。可执行 `:NeoParsersInstall` 安装支持的 parser，语法高亮、折叠和 Outline 仍交给 VS Code。

## VS Code 功能映射

空格是 Leader，下面的映射在编辑区普通模式使用。

| 按键 | VS Code 功能 |
| --- | --- |
| `空格 ff` | Quick Open |
| `空格 fg`、`g/` | 全局内容搜索 |
| `空格 fb`、`空格 fr` | 已打开编辑器、最近打开 |
| `空格 e`、`空格 :` | 资源管理器、命令面板 |
| `空格 ?` | 快捷键设置入口；Lua 映射参见本文件和 rc |
| `空格 bd`、`空格 tt` | 关闭当前编辑器、切换集成终端 |
| `gd`、`gD`、`gy`、`gI` | 定义、声明、类型定义、实现 |
| `gr`、`gA` | 引用 |
| `K`、`gh` | 悬浮文档 |
| `空格 cr`、`cd` | 重命名 |
| `空格 ca`、`g.` | 代码操作，亦支持可视选区 |
| `空格 =` | 格式化文档，可视模式格式化选区 |
| `[d`、`]d`、`空格 xx` | 诊断导航、Problems |
| `gs`、`gS`、`空格 co` | 文件符号、工作区符号、Outline |
| `空格 wv/ws` | 向右或向下拆分编辑器 |
| `空格 wh/wj/wk/wl` | 相邻编辑器组 |
| `空格 gg`、`[c`、`]c` | Source Control、修改导航 |
| `空格 gd`、`空格 gD` | 当前仓库工作区或暂存区差异 |
| `空格 gh`、`空格 gl` | 文件 Timeline、提交图 |

F2、F12 及 Mac 的 Cmd 系列快捷键使用 VS Code 默认行为。Ctrl 翻页由 VSCode Neovim 提供默认传递；不再加载原终端 `Ctrl+f` 搜索、`Ctrl+b` 文件树或 `Ctrl+h/j/k/l` tmux 导航映射。插入模式的补全、Tab、Shift+Tab、Enter 和代码片段由 VS Code 处理。

字体、相对行号、主题、折叠、Sticky Scroll、补全显示策略属于 VS Code 设置。C/C++ 等语言服务需要对应 VS Code 扩展；不会读取 Neovim `local.lua` 中的语言服务器参数。

## Remote SSH

使用默认的本地 VSCode Neovim 扩展宿主，本机运行 Neovim 和 parser。远端项目的语言扩展按需在 SSH 目标运行。不强制设置 `remote.extensionKind`，不修改 Teleport 配置。

## 验证

终端配置检查：

```sh
nvim --headless '+luafile tests/neovim/smoke.lua'
```

在仓库根目录运行真实 VS Code 扩展集成检查：

```sh
python3 tests/neovim/run-vscode-tests.py --output /tmp/neovim-vscode-results
```

测试使用临时用户目录、独立扩展目录和临时项目，启动一个隔离的 VS Code 窗口；不加载用户工作区或修改用户文件。报告和应用日志保存到指定目录。测试依赖本机已有 VS Code、VSCode Neovim、Neovim、插件和 parser，不下载依赖。

集成检查覆盖结构跳转、导航历史、模板与 Lambda 文本对象、编辑操作、Surround、点重复、EasyAlign、Python、UTF-16 位置转换、大文件及 parser 缺失处理。真实远端 VS Code 语言服务和物理键盘的系统级快捷键需要在日常远程窗口中确认。

本次本地验证通过：终端 smoke 54 项断言、真实 VS Code 扩展集成 31 项检查。`ssh omni-lfn-fujl6` 成功返回用户 `hque` 和主机名；未启动真实远程 VS Code 窗口验证语言扩展。完整集成报告位于本次备份目录的 `validation/report.json`。

## 本次备份

```text
~/.local/state/config-backups/vscode-neovim-20261129-211115/
```

其中保存完整原 Neovim 配置、原 `settings.json`、原 `keybindings.json` 和扩展禁用状态。回滚时恢复相应文件并重载 VS Code；若仅需立即停止集成，可禁用 VSCode Neovim。没有向远端 Git 仓库提交或推送。
