# 可迁移的 Zsh 配置

从当前机器实际生效的配置整理：LCARS 主题、Oh My Zsh 的 git/autojump、zsh-autosuggestions、lsd 别名、十万条共享历史、fzf-tab 补全、语法高亮及 fzf 图片、PDF、HTML、JSON、CSV 预览。支持 macOS（Homebrew）及 Debian/Ubuntu（apt）；其他 Linux 可自行装依赖后运行 `--skip-packages`。

## 新机器恢复

准备 `git`、`bash` 和网络连接。macOS 需要先安装 [Homebrew](https://brew.sh)，Linux 需要 apt 或 Homebrew。然后运行：

```bash
git clone --branch zsh --single-branch https://github.com/quehengrong/vim-conf.git ~/vim-conf
cd ~/vim-conf
bash zsh/install.sh
exec zsh
```

已有仓库时先确认没有未提交修改，再 `git fetch origin`、`git switch zsh`、`git pull --ff-only`，之后执行安装脚本。不要在其他配置分支的工作目录上强行切分支；需要同时使用 Neovim 分支时，请为 zsh 单独 clone 或建立 worktree。

脚本通过 Brewfile 或 apt 安装 fzf、autojump、lsd、bat、chafa、poppler、Python；apt 还会安装 zsh。macOS 使用系统 zsh。Oh My Zsh、自动建议、fzf-tab 和语法高亮插件由 Git 安装，首次安装使用脚本中固定的提交，已有安装保持原样。安装中断可重新运行。apt 可能要求 sudo 密码；较旧的发行版如无 lsd 包，请自行安装依赖，再用 `bash zsh/install.sh --skip-packages`。

macOS 自动安装 Meslo Nerd Font，仍需在终端设置中选中它。Linux 请在运行终端的机器上安装并选用任意 Nerd Font（SSH 场景也是本地终端）。可选：运行 `chsh -s "$(command -v zsh)"` 改默认 shell，然后重新登录；安装脚本不会修改默认 shell。

如果依赖已备齐：

```bash
bash zsh/install.sh --skip-packages
```

此选项仅跳过系统包安装，仍会下载尚未安装的 Oh My Zsh、三个插件及 HTML 截图运行环境。Linux 如缺少浏览器系统依赖，可运行 `bash zsh/install-html-preview.sh --system-deps`。

## 内容与操作

- LCARS：彩色目录、Git 状态、时钟和命令耗时，保留本机主题文件和作者署名。
- `j 关键词`：autojump 跳转曾访问的目录。
- 自动建议：输入历史命令前缀，按右方向键接受建议。
- 语法高亮：输入过程中标识命令、参数与字符串，帮助发现拼写错误。
- Tab：fzf-tab 模糊选择补全项，适用于路径、Git 分支等；`cd` 的候选目录可预览内容。
- ↑ / ↓：按当前输入前缀查找历史，兼容两种常见终端方向键序列。
- `Ctrl-X Ctrl-E`：用 `$EDITOR` 编辑当前长命令，保存退出后回填命令行，按回车执行。
- `ls` / `ll` / `la` / `lla` / `lt`：lsd；缺少 lsd 时列表别名退回系统 ls。
- `Ctrl-R` 搜历史、`Ctrl-T` 找文件、`Alt-C` 找目录；历史搜索里 `Ctrl-/` 展开预览。`Ctrl-T` 文件搜索默认显示右侧预览，同样用 `Ctrl-/` 切换。文件优先用 bat 高亮（Debian/Ubuntu 的 batcat 也支持），最多显示 200 行，目录最多显示 80 行；缺少 bat 时退回文本预览。
- 支持 pbcopy / Wayland wl-copy / X11 xclip 时，历史搜索 `Ctrl-Y` 复制。Linux 可自行安装 wl-clipboard 或 xclip。
- 保留 100000 条历史、多终端共享、去重；空格开头的命令不写入历史。历史文件本身不入库。
- 有 nvim 时 `vim` 指向 nvim，否则沿用 vim；本安装不安装或覆盖编辑器配置。
- `,rc` 编辑配置，`,source` 重新加载。通用修改应在仓库提交，机器独有设置写到 `~/.zshrc.local`。
- 保留本机已有 CLI 偏好：安装 codex / claude / agy 后，其同名别名分别附加 `--yolo` / `--dangerously-skip-permissions` / `--dangerously-skip-permissions`。这些参数跳过工具权限确认；用 `command codex` 等可绕过别名。脚本不安装这些 CLI。

fzf 优先用官方 `fzf --zsh`，旧版本加载发行版的 shell 集成文件，仅初始化一次，不读取旧 `~/.fzf.zsh`。参见 [fzf 上游说明](https://github.com/junegunn/fzf#setting-up-shell-integration) 和 [自动建议安装说明](https://github.com/zsh-users/zsh-autosuggestions/blob/master/INSTALL.md)。

## 文件与边界

- `.zshrc`：通用交互配置。
- `interactive.zsh`：五项增强、插件加载顺序与快捷键，可单独接入已有配置。
- `preview.sh`：按文件类型分发预览，处理带空格及特殊字符的路径。
- `render-html.py` / `install-html-preview.sh` / `requirements-html.txt`：HTML 截图、独立运行环境和固定版本依赖。
- `render-data.py`：仅用 Python 标准库格式化 JSON 和 CSV。
- `themes/lcars.zsh-theme`：当前生效主题；显式加载 zsh/datetime，保证计时变量可用。
- `install.sh`：安装依赖、自动备份和建立绝对路径软链接。
- `Brewfile`：Homebrew 依赖清单。

不包含 API、密钥、HTTP/SOCKS 代理、代理服务、网关 env、历史、凭据、OrbStack 等本机应用初始化；也不迁移原 `.zprofile`。旧 Powerlevel10k 配置未在当前机器启用，因此不作为恢复默认项。

`~/.zshrc.local` 在通用设置之后、交互增强之前加载，不由脚本生成、不入库。可以放置本机 PATH、工具初始化或个人覆盖。自定义 `ZDOTDIR` 的环境不受本安装脚本支持，脚本会直接提示退出。

## 备份、更新和恢复

安装会把原 `~/.zshrc` 和同名 LCARS 主题移动到 `~/.local/state/vim-conf-zsh/backups/<时间.随机后缀>/`，然后建立软链接；重复执行时正确的链接不再备份。已有 Oh My Zsh 和插件目录不会被重置。请保留仓库所在目录，否则链接失效。

通用配置更新：在 zsh 分支执行 `git pull --ff-only`；软链接立即指向更新后的文件，重新打开 zsh 生效。第三方依赖不自动更新；需要升级时显式更新依赖，并验证后调整安装脚本里的固定提交。

回滚时先查看安装输出里的 Backup 路径，删除指向本仓库的 `~/.zshrc` 链接，再将该备份目录中的 `.zshrc` 移回家目录；主题同理。新机器没有原配置时，不会创建对应备份。安装脚本不会触碰 `.zprofile`、`.zshenv` 或其他配置。

## 验收

```bash
zsh -n zsh/.zshrc
bash -n zsh/install.sh
zsh -ic 'print -r -- "theme=$ZSH_THEME plugins=$plugins"; whence -w _zsh_autosuggest_start fzf-history-widget fzf-tab-complete _zsh_highlight; alias ll; print -r -- "$HISTSIZE/$SAVEHIST"'
```

另开交互终端，检查主题、建议、`j`、Tab 补全、方向键前缀搜索、`Ctrl-X Ctrl-E`、`Ctrl-R` / `Ctrl-T` / `Alt-C`。重复 `source ~/.zshrc` 后检查 Tab 仍然工作。无图形环境时没有剪贴板快捷键属于正常降级。

## 接入已有配置

希望保留现有 `.zshrc` 时，先安装 bat，再运行以下命令（只安装 Git 插件，不替换配置，不安装系统包）：

```bash
bash zsh/install.sh --plugins-only
```

在已有 `.zshrc` 最后添加下面一行，将路径改为实际仓库路径：

```zsh
source "$HOME/vim-conf/zsh/interactive.zsh"
```

需要在这之前完成 Oh My Zsh（或 compinit）和 fzf 初始化；删除或注释原来单独加载自动建议/语法高亮的语句，由本模块按 fzf-tab → 自动建议 → 语法高亮的顺序加载。语法高亮保持为最后一个插件。本模块会设置 Ctrl-T 预览选项；自定义这些选项可放在 source 后面。

加载顺序依据 [fzf-tab 说明](https://github.com/Aloxaf/fzf-tab#install) 与 [语法高亮安装说明](https://github.com/zsh-users/zsh-syntax-highlighting/blob/master/INSTALL.md)。

## Ctrl-T 图片与 PDF 预览

在 iTerm2 中直接按 `Ctrl-T` 搜索文件，选中图片时右侧显示图片，选中 PDF 时显示第一页。`Ctrl-/` 隐藏或显示预览，回车仍然是将所选路径插入命令行。保留原有 bat 文本预览和目录预览，无需启动额外文件管理器。

已有安装更新后，在 macOS 执行：

```bash
brew install chafa poppler
source ~/.zshrc
```

Debian/Ubuntu 对应 `sudo apt-get install chafa poppler-utils`。新机器运行安装脚本即可安装这些依赖。

- iTerm2 优先使用自带的 imgcat 显示原图，找不到时使用 Chafa 的 iTerm2 原生协议；尺寸跟随 fzf 预览窗格。Chafa 渲染时动画仅显示静态帧。
- PDF 用 Poppler 渲染第一页，长边最多 1600 像素。缩略图缓存位于 `${XDG_CACHE_HOME:-~/.cache}/vim-conf-zsh/previews/`，按原路径及文件大小、修改时间等元数据生成缓存键；原文件元数据变化后重新生成。缓存留在本机，不入库，需要时可删除该目录释放空间。
- 普通终端、tmux 或 Zellij 内默认降级为字符画，避免未配置图形透传时显示异常。要看原生图片，请先在 iTerm2 的普通标签页使用。
- 缺少图像渲染依赖时显示文件信息；PDF 无法转图时尽可能提取第一页文字。加密、损坏或不受支持的文件可能无法预览。
- 保留 `TERM_PROGRAM` 等终端环境变量，iTerm2 原生模式检测使用 `TERM_PROGRAM=iTerm.app`。

实现参照 [fzf 图片预览示例](https://github.com/junegunn/fzf/blob/master/bin/fzf-preview.sh)、[Chafa 输出格式](https://hpjansson.org/chafa/man/) 与 [iTerm2 图片协议](https://iterm2.com/documentation-images.html)。

## HTML、JSON 和 CSV

这三种格式同样直接集成到 `Ctrl-T` 右侧预览，不需要改变按键习惯。

**HTML**：使用独立的无界面 Chromium 渲染 1200 × 900 的首屏截图，再按图片方式显示。支持所选 HTML 同目录及子目录中的 CSS、字体和图片。JavaScript 不执行，外部网络资源不加载，因此依赖 CDN 或 JavaScript 才能生成内容的页面可能显示不完整。浏览器不使用你的日常浏览器配置。

首次更新已有机器时运行：

```bash
bash zsh/install-html-preview.sh
```

新机器的主安装脚本会自动执行它。Playwright 版本固定在 `requirements-html.txt`，需要 Python 3.10 或以上版本；Python 虚拟环境及无界面 Chromium 保存在 `${XDG_DATA_HOME:-~/.local/share}/vim-conf-zsh/html-preview-venv/`。Linux 需要系统浏览器依赖时运行 `bash zsh/install-html-preview.sh --system-deps`；主安装脚本的 Linux 完整安装模式会自动处理。首次安装需下载浏览器。

HTML 截图及资源依赖清单保存在与 PDF 相同的预览缓存目录，HTML、已加载的本地 CSS 或图片等文件发生变化后会重新截图。缺少运行环境或截图失败时退回 HTML 源码高亮。

**JSON**：自动缩进、保留中文并使用 bat 高亮，最多显示 200 行格式化内容；超过 2 MiB 或格式无效时退回源码预览。

**CSV / TSV**：首行作为表头，展示最多 50 行数据；支持带引号的逗号、多行字段、UTF-8 BOM 与 UTF-16 BOM。表格宽度适配预览窗格，过长字段会截断，隐藏的行列会提示。多行单元格用 `↵` 标识。CSV / TSV 仅需 Python 3，不依赖浏览器。
