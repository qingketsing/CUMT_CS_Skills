# 控制电脑的 MCP：agent-desktop 的安装与接入 DSH

本机现状（已核对）：

- `agent-desktop` 1.4.1，npm 全局安装：`C:\Users\ljw32\AppData\Roaming\npm\node_modules\agent-desktop`，命令入口 `agent-desktop`（`.ps1/.cmd` shim）。
- DSH 版本 0.2.2-rc.5（profile `desktop`，`$DSH_HOME` = `C:\Users\ljw32\.dsh`）。
- 提供 `mcp__desktop__*` 工具的 bundle：`@local/agent-desktop-mcp`，源目录 `C:\Users\ljw32\Documents\deepseek-harness\default-workspace\bundles\agent-desktop-mcp`（profile 里以 `link:` 方式依赖）。
- MCP 服务器进程：`agent-desktop mcp`（stdio），由 `@deepseek-ai/dsh-mcp-client` 拉起；工具名形如 `mcp__desktop__desktop_list_apps`。

## 一、安装 CLI（agent-desktop）

前置：本机要有 Node.js + npm（`node -v`、`npm -v`）。

Windows（PowerShell）：

```powershell
npm install -g agent-desktop
agent-desktop --version      # 期望 1.x
agent-desktop status         # 平台/权限/可用 surfaces
```

- macOS/Linux 也可 `brew install agent-desktop`；macOS 首次需授权辅助功能：`agent-desktop permissions --guide`。
- 若 `agent-desktop` 命令找不到：确认 npm 全局 prefix 在 PATH（Windows 默认 `%APPDATA%\npm`），重开终端；或用 `npm root -g` 找到包路径。
- 直连二进制（不走 JS 启动器）：从 GitHub Releases 下载对应平台压缩包，helper 与可执行文件放同一目录。

## 二、在 DSH 里注册成 MCP 服务器

DSH 用 `@deepseek-ai/dsh-mcp-client` 连接 MCP；把连接写成一个**配置型 bundle**（只含 patch、没有代码）：

1）建 bundle 目录（例如 `...\bundles\agent-desktop-mcp\`），放两个文件：

`package.json`：

```json
{
  "name": "@local/agent-desktop-mcp",
  "version": "1.0.0",
  "private": true,
  "type": "module",
  "description": "Registers the local agent-desktop MCP server (stdio) for this DSH profile.",
  "dsh": { "bundle": { "patch": "./cordis.patch.yml" } }
}
```

`cordis.patch.yml`：

```yaml
- insert:
    - id: mcp-desktop
      name: '@deepseek-ai/dsh-mcp-client'
      config:
        serverName: desktop
        transport: stdio
        command: agent-desktop
        args: ['mcp']
        startupTimeoutMs: 30000
        failOnStartupError: false
```

> `serverName: desktop` 决定工具前缀 `mcp__desktop__*`。`failOnStartupError:false` 表示 MCP 起不来时不影响 DSH 启动。
> 其它 MCP 同理：`transport: streamable-http` + `url`；或 stdio 用 `command`/`args`/`env`/`cwd`。凭据用 Loader 的 `!!js` 引用，别把密钥写进对话。

2）把这个 bundle 挂进 profile（`%DSH_HOME%\profiles\desktop\package.json`）：

```json
{
  "dependencies": {
    "@local/agent-desktop-mcp": "link:C:/Users/ljw32/Documents/deepseek-harness/default-workspace/bundles/agent-desktop-mcp"
  },
  "dsh": {
    "profile": {
      "bundles": [
        "@deepseek-ai/dsh-base",
        "@deepseek-ai/dsh-web-app",
        "@local/agent-desktop-mcp"
      ]
    }
  }
}
```

- 路径用正斜杠；Windows 上也可 `link:C:\...` 但建议统一 `/`。
- 也可在 DSH 的插件管理（`plugin_manager` 工具的 `list_bundles` / `install_bundle`）里安装或启用本地 bundle；装完用 `list_bundles` 应看到 `@local/agent-desktop-mcp`，`enabled: true`，`availability: profile`，`source: link:<路径>`。

3）重启 DSH Desktop（关闭整个应用再打开；bundle 列表在启动时装载）。

4）验证：工具列表出现 `mcp__desktop__desktop_list_apps` 等；调用一次 `desktop_list_apps` 应返回当前运行的窗口/应用。

## 三、常用工具（命名空间 `mcp__desktop__*`）

- 观察：`desktop_screenshot`（可带 `output_path` 直接落盘）、`desktop_snapshot`、`desktop_find`（按 role/name/text 找 ref）、`desktop_list_windows` / `desktop_list_apps`。
- 操作：`desktop_click(@ref)`、`desktop_type`、`desktop_press`（combo）、`desktop_set_value`、`desktop_select`、`desktop_scroll`、`desktop_drag`。
- 策略限制：带"physical pointer"的动作（如 `desktop_mouse_click` 的 `xy`、`desktop_hover`）需要 headed 模式；本会话的政策可能拒绝部分移动指针操作；MCP 工具调用仍受会话审批策略约束。`desktop_click` 走可访问性 API（semantic），通常可用。

## 四、排错

| 现象 | 原因 | 处理 |
|---|---|---|
| 工具里没有 `mcp__desktop__*` | bundle 未装/未启用，或 DSH 未重启 | `plugin_manager list_bundles` 看 `@local/agent-desktop-mcp` 的 enabled；查 profile package.json 的 bundles 数组；重启 DSH |
| 启动报 spawn 失败/找不到命令 | `agent-desktop` 不在 PATH（Windows npm 全局 shim 目录） | 确认 `%APPDATA%\npm` 在 PATH，或把 `command` 改为绝对路径 |
| macOS 上点击无反应 | 缺 Accessibility 权限 | `agent-desktop permissions --guide` 按引导授权 |
| 工具调用被拒绝（approval/policy） | 会话权限策略 | 提高会话权限或对具体调用审批；必要时改用语义点击 |
| 连接超时 | MCP 启动慢 | 增大 `startupTimeoutMs`（如 60000） |
| 想换别的 MCP | — | 新建同类型配置 bundle，改 `serverName` / `transport` / `command` 或 `url` |

## 五、备选

profile 里还装过 `dsh-computer-use`（0.3.1，虚拟鼠标 + 原生视觉模型读截图，当前 `enabled:false`）。若不需要 agent-desktop 的可访问性树方式，也可换成它（同样通过 profile 的 bundles 数组启用）。
