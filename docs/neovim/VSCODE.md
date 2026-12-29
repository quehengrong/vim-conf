# VS Code 接入与配置维护

VSCode Neovim 使用同一个 `nvim/init.lua` 入口。`vim.g.vscode` 为真时加载编辑插件、结构解析和 VS Code 命令映射；终端继续使用完整插件、主题、LSP、补全和本机 `local.lua`。

## 启用

本机已安装 `asvetliakov.vscode-neovim`，`vscodevim.vim` 保持禁用。VS Code 用户设置中的接入字段为：

```json
"vscode-neovim.neovimExecutablePaths.darwin": "/opt/homebrew/bin/nvim",
"vscode-neovim.neovimInitVimPaths.darwin": "/Users/hque/.config/nvim/init.lua"
```

在已有 VS Code 窗口执行 `Developer: Reload Window`，或 `Neovim: Restart Extension`，加载新配置。

原有 `vim.*` 设置、Textobjects 的 Vim 模式设置和旧用户自定义快捷键已清除，原有字体、代理、主题、建议菜单等其他设置保留。不会从旧 VSCodeVim 设置迁移 `jj`、`L` 等映射；今后如需这些映射，直接维护 Lua rc。

用户 `keybindings.json` 保留 `nvim/vscode-keybindings.json` 中的 Explorer 路由和 Codex 全局切换路由：在编辑区按 `空格 e` 由 Lua rc 打开并聚焦文件树；文件树聚焦后再次按 `空格 e`，由 VS Code 关闭侧栏并返回编辑区。重命名、搜索等输入框拥有焦点时 Explorer 路由不生效。Codex 使用 `Cmd+Shift+A`，在 VS Code 窗口内不依赖编辑区焦点。换机器时将这些路由合并到 VS Code 的用户 `keybindings.json`。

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
| `nvim/vscode-keybindings.json` | Explorer 关闭路由及 Codex 全局切换路由 |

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
| `空格 gg` | 通过 `ChaitanyaShahare.lazygit` 扩展打开 Lazygit |
| `[c`、`]c` | 修改导航 |
| `空格 gd`、`空格 gD` | 当前仓库工作区或暂存区差异 |
| `空格 gh`、`空格 gl` | 文件 Timeline、提交图 |

F2、F12 及 Mac 的 Cmd 系列快捷键使用 VS Code 默认行为。Ctrl 翻页由 VSCode Neovim 提供默认传递；不再加载原终端 `Ctrl+f` 搜索、`Ctrl+b` 文件树或 `Ctrl+h/j/k/l` tmux 导航映射。插入模式的补全、Tab、Shift+Tab、Enter 和代码片段由 VS Code 处理。

字体、相对行号、主题、折叠、Sticky Scroll、补全显示策略属于 VS Code 设置。C/C++ 等语言服务需要对应 VS Code 扩展；不会读取 Neovim `local.lua` 中的语言服务器参数。

## 资源管理器分屏打开文件

在 Explorer 文件树中选中文件后：

| 按键 | 操作 |
| --- | --- |
| `Ctrl+V` | 在右侧新建编辑器组并打开选中文件 |
| `Ctrl+S` | 在下方新建编辑器组并打开选中文件 |

Mac 上这里使用 **Control**，不是 Command。路由仅在文件树聚焦、选中项为文件且不处于重命名或搜索输入框时生效，不修改编辑区的 Ctrl 按键或 `Cmd+S` 保存行为。

实现位于 `nvim/vscode-keybindings.json`，使用 `runCommands` 依次执行 `workbench.action.newGroupRight` 或 `workbench.action.newGroupBelow`，再执行 `explorer.openAndPassFocus`。这样会打开文件树当前选中的文件，并将焦点移到新编辑区；不会先复制当前编辑器文件再额外打开目标文件。

## Codex 上下文快捷键

以下绑定仅在 VS Code 环境加载，终端 Neovim 继续使用原有的 CLI 和 ACP Agent 映射。它们通过当前窗口的 Codex 原生命令处理文档，因此本地与 Remote SSH 窗口共用同一份 rc，不将远端文件路径改写为本地路径。

| 模式与按键 | 操作 | Codex 命令 |
| --- | --- | --- |
| 可视模式 `空格 as` | 将当前选区加入当前对话上下文 | `chatgpt.addToThread` |
| 普通模式 `空格 af` | 将当前文件加入当前对话上下文 | `chatgpt.addFileToThread` |
| 普通模式 `空格 aa` | 切换 Codex 所在侧栏，焦点保持在编辑区 | 当前 VS Code 使用原生右侧栏切换命令 |
| VS Code 全窗口 `Cmd+Shift+A` | 打开或关闭 Codex，不要求编辑区焦点 | 按侧栏实际显示状态选择打开或关闭命令 |

先用 `v` 或 `V` 选中代码，再直接按 `空格 as`，不要先按 Esc 清除选区。添加上下文不触发发送或创建新对话，后续在 Codex 输入框中补充需求并手动发送。Lua 实现位于 `nvim/lua/config/vscode_agent.lua`。

Mac 的全局组合键是 **Command+Shift+A**；“全局”指当前 VS Code 窗口内。该键在文件树、终端、编辑器输入框和 Codex 面板聚焦时均可用，不占用普通文字输入。用户路由优先于 VS Code 内置绑定，因此会覆盖该组合键在部分场景中的打开 Agents 窗口、聚焦聊天确认及执行通知首选操作；这些操作仍可从命令面板执行。路由结合 `sideBarVisible`、`auxiliaryBarVisible` 和当前活动容器判断实际状态；单独使用视图 `.visible` 上下文不足以判断整条侧栏是否已关闭。关闭 Codex 只隐藏其所在侧栏，不清空对话。

`空格 aa` 在普通模式切换 Codex 所在侧栏并将焦点保留或返回编辑区，可反复执行。要从 Codex 提问框等其他区域切换，使用全局组合键。资源管理器所在主侧栏也可使用 VS Code 默认的 `Cmd+B` 全窗口切换。

当前安装版本的原生命令通过文件路径和选中行范围附加上下文，选择半行也会按行引用。需要附加未保存的修改时先保存文件；尚未保存到磁盘的 Untitled 文档不受这两个原生上下文命令支持。

当前 VS Code 窗口需要安装并启用官方 Codex 主扩展 `openai.chatgpt`；`openai.codex-audio` 仅为辅助扩展。Remote SSH 窗口也需启用支持该窗口的 Codex 主扩展，按 VS Code 扩展页的运行位置提示配置。本地 Neovim 无需在远端再次安装；扩展未就绪时会提示，不自动回退到 CLI，也不自动发送。

本机和 `omni-lfn-fujl6` 的 VS Code Server 均已安装 Codex 主扩展 `26.1120.50957`，并核对三个命令存在。重载相应窗口后打开 Codex，按界面提示登录。新增测试在真实 VS Code 中使用记录型命令处理器检查选区、文档 URI 和侧栏命令传递，包含中文与 Emoji；测试不发送请求。整套集成检查 36 项通过，终端回归 55 项通过；登录后的真实对话附件交互未由这些测试覆盖。

命令定义见 [Codex IDE 官方命令说明](https://learn.chatgpt.com/docs/ide/commands)。

真实 Codex 面板切换测试可运行：

```sh
python3 tests/neovim/run-vscode-tests.py --suite codex-toggle --output /tmp/codex-toggle-results
```

该测试使用已安装的 Codex 主扩展，不发送消息。6 项检查已通过，覆盖编辑区重复切换、文件树、终端、输入框和 Codex 焦点，以及保留 Explorer。

## Source Control 全键盘操作

`空格 gg` 现在调用已安装的 `ChaitanyaShahare.lazygit` 扩展命令 `lazygit.openLazygit`，使用 Lazygit 自身的全键盘操作；退出通常按 `q`。本机或远程集成终端所在环境需要能够执行 `lazygit`。终端原生 Neovim 的 Git 映射保持原样。

如需使用 VS Code 原生 Source Control，可通过命令面板执行 `View: Show Source Control`。以下是原生界面的键盘操作参考。文件列表由 VS Code 接收键盘事件；VSCode Neovim 已为列表提供 `j/k`、`h/l` 等导航。提交消息框属于输入区域，输入其中的 `j/k` 会写入消息，因此需先用 Tab 切换焦点。

| 位置或任务 | 按键与操作 |
| --- | --- |
| 从代码进入 Source Control | 命令面板执行 `View: Show Source Control` |
| 消息框、按钮、文件树之间切换 | `Tab` / `Shift+Tab`，观察焦点边框；方向键也可在树中导航 |
| 文件列表上下移动 | `j/k` 或方向键 |
| 分组折叠、展开 | `h/l` 或左右方向键 |
| 打开选中文件的差异 | `Enter` |
| 列表首尾 | `gg` / `G`，仅在列表聚焦时 |
| 审阅差异中的修改 | 普通模式 `[c` / `]c`；也可按 `F7` 打开 Accessible Diff Viewer，`Shift+F7` 反向导航，`Esc` 退出 |
| 暂存当前文件 | 先 Enter 打开该文件差异，再 `Cmd+Shift+P`，执行 `Git: Stage Changes` |
| 取消当前文件暂存 | 先打开 Staged Changes 中该文件，再通过命令面板执行 `Git: Unstage Changes` |
| 暂存部分行 | 在差异编辑器右侧选择所需行，通过命令面板执行 `Git: Stage Selected Ranges` |
| 输入提交消息 | 回到 Source Control，用 `Tab` / `Shift+Tab` 聚焦消息框并输入 |
| 提交 | 消息框聚焦时按 `Cmd+Enter`，确认当前暂存范围与 Git 的提示 |
| 切换分支、推送 | 命令面板执行 `Git: Checkout to...`、`Git: Push` 等命令 |
| 回到第一个编辑器组 | `Cmd+1`；其他组使用 `Cmd+2`、`Cmd+3` 等 |
| 显示或隐藏主侧栏 | `Cmd+B` |

一条原生界面的常用流程：打开 Source Control → Tab 到 Changes 文件列表 → `j/k` 选择文件 → Enter 审阅差异 → 命令面板暂存当前文件 → 回到 Source Control 输入提交消息 → `Cmd+Enter`。

命令面板支持模糊搜索。在中文界面中可搜索“Git”“暂存”“取消暂存”“提交”等关键词；命令名称以当前语言包显示为准。暂存前先打开目标文件，可明确当前文件上下文，避免把操作误用于其他打开的文件。仅查看和暂存不会自动推送；推送使用独立的 Git 命令。

这套流程使用现有原生快捷键及扩展已有的列表导航，不增加 Source Control 按键路由。Explorer 的 `空格 e` 路由继续独立生效。官方说明见 [暂存与提交](https://code.visualstudio.com/docs/sourcecontrol/staging-commits) 和 [SCM 提交消息输入](https://code.visualstudio.com/api/extension-guides/scm-provider)。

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
