# ZCode 接入 ChatGPT (Codex)（Windows 版）

把 ZCode 桌面端（Windows）通过本地桥接接入本机 `codex app-server`，走你自己的 ChatGPT / Codex 登录态：

```
ZCode ──► 127.0.0.1:9099 (zcode-chatgpt-bridge, Node) ──► codex app-server（本机登录态）
```

> 与 Command Code 代理是**两个独立项目**：本仓库只负责 ChatGPT/Codex 渠道（9099），Command Code 渠道在 `zcode-commandcode-windows-bridge`。本仓库只含代码与脱敏模板，**不含任何真实 API Key / 登录态**。

## 桥接原理

桥接是一个零依赖的本地 HTTP 服务（原生 TS，`--experimental-strip-types` 直接运行），把 ZCode 的 OpenAI Responses 请求翻译为本机 `codex app-server` 的 RPC 调用，登录态从 `%USERPROFILE%\.codex\auth.json` 复制到隔离目录使用，不改动你机器上的默认 Codex 配置。

| ZCode 供应商 | providerId | 接口协议 | Base URL | 模型（示例，以你的账号目录为准） |
|---|---|---|---|---|
| ChatGPT | `chatgpt-bridge` | `openai-responses` | `http://127.0.0.1:9099/v1` | `gpt-6-luna`、`gpt-6.2-sol`、`gpt-5.6-luna` |

## 目录结构

```
zcode-chatgpt-bridge/src/
  main.ts            入口（serve / status / login 等命令）
  server.ts          HTTP 服务（127.0.0.1:9099）+ 桥接令牌
  gateway.ts         Responses API 网关（会话 / 工具调用 / 压缩）
  codex.ts           codex app-server RPC 客户端
  runtime.ts         隔离运行时（codex-home / workspace / auth 复制）
  zcode.ts / log.ts  ZCode 配置同步 / 日志
scripts/
  start-chatgpt-bridge.cmd  启动桥接（自动探测原生 codex.exe，日志重定向到 logs\）
  bridge-launch.vbs         隐藏启动桥接（无窗口，守护用）
  watchdog.ps1              每 5 秒巡检 9099，挂了自动复活（互斥锁单例）
  watchdog-launch.vbs       隐藏启动看门狗
zcode-config/providers.redacted.json  脱敏后的供应商 + 模型规则模板（apiKey 已替换）
```

桥接运行时状态在 `%USERPROFILE%\.local\share\zcode-chatgpt-bridge\`（`codex-home\`、`workspace\`、`auth-token`），不在仓库目录内。

## 前置条件

1. 在 Windows 上装好 Codex 并登录（`codex` 能正常跑起来，登录态在 `%USERPROFILE%\.codex\auth.json`）
2. Node.js 22+（原生 TS 运行，需 `--experimental-strip-types`，Node 22+ 默认支持）
3. ZCode 桌面端（Windows 版）

> **Codex CLI 版本要求 ≥ 0.118**（推荐最新，`npm i -g @openai/codex@latest`）。旧版（0.118 之前）无法解码新版服务端模型目录，会导致任何模型都报 `model_not_in_accessible_catalog`。另外 0.118 起 `codex app-server` 移除了 `--stdio` 旗标（stdio 已是默认传输），本仓库的 `src/codex.ts` 已做相应处理，不要再把 `--stdio` 加回去。

## 一、启动桥接

手动：

```
scripts\start-chatgpt-bridge.cmd
```

等价于：

```
set BRIDGE_CWD=%USERPROFILE%\.local\share\zcode-chatgpt-bridge\workspace
node --experimental-strip-types zcode-chatgpt-bridge\src\main.ts serve
```

Windows 关键点：Node 22 的 `spawn` 无法直接执行 npm 的 `.cmd` 垫片，所以桥接必须通过环境变量 `CODEX_BIN` 拿到原生 `codex.exe` 的完整路径。启动脚本会自动在 `%APPDATA%\npm\node_modules\@openai\codex\` 下探测；装在别处时手动 `set CODEX_BIN=...` 再启动。桥接令牌自动生成/读取于 `%USERPROFILE%\.local\share\zcode-chatgpt-bridge\auth-token`。

常驻推荐（开机自启 + 挂了自动复活）：在 `%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\` 放一个快捷方式，目标指向 `scripts\watchdog-launch.vbs`。看门狗通过 explorer 委托以隐藏窗口拉起桥接，无可误关的窗口。

## 二、在 ZCode 里配置供应商

| 字段 | 值 |
|---|---|
| 名称 | `ChatGPT` |
| 类型 | API Key |
| 接口 | `openai-responses` |
| Base URL | `http://127.0.0.1:9099/v1` |
| API Key | `%USERPROFILE%\.local\share\zcode-chatgpt-bridge\auth-token` 文件的值（桥接重新生成令牌时同步改成最新值） |

模型与参数照 `zcode-config/providers.redacted.json` 填。**可用模型以你的 Codex 账号目录为准**：先请求 `GET http://127.0.0.1:9099/v1/models` 看账号实际可用的模型列表，再填进 ZCode。

## 三、验证

桥接启动后发一条短消息试模型。注意：SSE 流式响应里 HTTP 200 不代表成功（错误在流内事件里）——以响应中出现真实文字、且 `status: completed` 为准。日志：`logs\chatgpt-bridge.log`；看门狗日志：`logs\watchdog.log`。

## 四、Windows 注意事项（已核对桥接源码）

- `main.ts` 的自动安装/常驻逻辑只支持 macOS（`launchctl`）与 Linux（`systemd`），Windows 上没有服务分支。所以 Windows 请用上面的 `serve` 脚本或看门狗，不要指望它自动注册成服务。
- 代码里打开登录页用的是 `xdg-open`（意在 Linux），Windows 登录请直接复制终端输出的 `authUrl` 粘贴到浏览器。

## 安全提醒

- `auth-token` / `credentials.local.json` 含真实密钥，已被 `.gitignore` 排除，**不要提交到 git、不要外传**；登录态文件（`~\.codex\auth.json`）更不可入库。
- 桥接只绑定 `127.0.0.1`，不要把端口映射到公网。
