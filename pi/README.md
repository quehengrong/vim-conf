# Pi Coding Agent Setup

个人 **Pi Coding Agent** 插件清单与同步配置，便于在新机器上一键还原相同的插件环境。

> 注意：本目录只保存插件清单与脱敏模板，**不包含** `auth.json`、`models.json`、`mcp-adapter.json` 等包含 API Key / 内部端点 / 凭据的本地文件。

## 目录结构

| 文件 | 说明 |
| --- | --- |
| `plugins.txt` | Pi 插件安装清单（`pi install` 源列表） |
| `install.sh` | 一键批量安装 `plugins.txt` 中所有插件的脚本 |
| `settings.template.json` | 脱敏后的 `~/.pi/agent/settings.json` 参考配置 |
| `README.md` | 本说明 |

## 已配置插件列表（11 个）

### 核心能力

| 插件 | 安装源 | 作用 |
| --- | --- | --- |
| `pi-mcp-adapter` | `npm:pi-mcp-adapter` | MCP 服务器接入与管理工具适配器（配合关闭 `-builtin:mcp`） |
| `pi-subagents` | `npm:pi-subagents` | 子 Agent 委派、并行与工作流编排 |
| `pi-web-access` | `npm:pi-web-access` | 联网搜索、网页 / PDF / 视频抓取与内容检索 |
| `billion-context-pi` | `npm:billion-context-pi` | 长对话分层上下文压缩（ACP）与检索解压 |
| `@juicesharp/rpiv-ask-user-question` | `npm:@juicesharp/rpiv-ask-user-question` | 结构化澄清问答 UI |

### 效率、规划与界面增强

| 插件 | 安装源 | 作用 |
| --- | --- | --- |
| `pi-interactive-shell` | `npm:pi-interactive-shell` | 在 TUI 浮层中运行可接管的交互式命令（`ssh` / `vim` / `git rebase -i` 等） |
| `@ff-labs/pi-fff` | `npm:@ff-labs/pi-fff` | 基于 FFF 的极速模糊文件与内容搜索 |
| `@narumitw/pi-plan-mode` | `npm:@narumitw/pi-plan-mode` | 只读 `/plan` 规划协作模式 |
| `@juicesharp/rpiv-todo` | `npm:@juicesharp/rpiv-todo` | 常驻 Todo 进度浮层（跨 `/reload` 与压缩保留） |
| `pi-btw` | `npm:pi-btw` | `/btw` 侧边提问，不污染主对话上下文 |
| `@narumitw/pi-statusline` | `npm:@narumitw/pi-statusline` | 底部状态栏（模型、Git 分支、上下文占用与 Token 信息） |

## 快速安装

### 方式一：使用脚本一键安装

```bash
chmod +x pi/install.sh
./pi/install.sh
```

### 方式二：手动逐个安装

```bash
while IFS= read -r line; do
  pkg="$(echo "$line" | sed 's/#.*//' | xargs)"
  [ -n "$pkg" ] && pi install "$pkg"
done < pi/plugins.txt
```

安装完成后，在 Pi 会话内执行 `/reload` 或重新启动 `pi` 即可生效。

## 配置文件说明

`pi install` 会自动把插件写入 `~/.pi/agent/settings.json` 的 `packages` 字段。
如果启用了 `pi-mcp-adapter`，建议在 `~/.pi/agent/settings.json` 中保留：

```json
{
  "extensions": [
    "-builtin:mcp"
  ]
}
```

完整插件清单模板见 `pi/settings.template.json`；模型和 Provider 配置（`defaultProvider` / `defaultModel`、`models.json`、`auth.json`）请按各台机器本地环境单独配置，切勿提交到公开仓库。
