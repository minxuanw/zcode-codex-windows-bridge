@echo off
rem zcode-chatgpt-bridge: ZCode -> local `codex app-server` (your own ChatGPT/Codex login)
rem zcode-chatgpt-bridge：ZCode -> 本机 `codex app-server`（使用你自己的 ChatGPT/Codex 登录态）
rem ZCode provider baseUrl: http://127.0.0.1:9099/v1 , protocol openai-responses
rem ZCode 供应商 Base URL：http://127.0.0.1:9099/v1，协议 openai-responses
rem Prerequisite: Codex installed and logged in (~\.codex\auth.json). The bridge copies that
rem login into an isolated home (~\.local\share\zcode-chatgpt-bridge\codex-home\).
rem 前置条件：已安装并登录 Codex（~\.codex\auth.json）。桥接会把登录态复制到隔离目录
rem （~\.local\share\zcode-chatgpt-bridge\codex-home\）使用，不改你默认的 Codex 配置。
rem Windows note: main.ts auto-install/service logic only supports macOS (launchctl) / Linux
rem (systemd). On Windows run serve via this script (or the watchdog in scripts\).
rem Windows 注意：main.ts 的自动安装/常驻逻辑只支持 macOS 与 Linux，Windows 没有服务分支。
rem 在 Windows 上用本脚本直接运行 serve，或用 scripts\ 里的看门狗常驻。
rem Node 22 spawn cannot exec npm .cmd shims, so CODEX_BIN must point at the native codex(.exe).
rem Node 22 的 spawn 无法直接执行 npm 的 .cmd 垫片，所以 CODEX_BIN 必须指向原生 codex(.exe)。
rem The auto-detect below finds it under %APPDATA%\npm\node_modules\@openai\codex\*\codex.exe;
rem override by setting CODEX_BIN beforehand if your install differs.
rem 下面的自动探测会在 %APPDATA%\npm\node_modules\@openai\codex\ 下找原生 codex.exe；
rem 如果你的安装位置不同，启动前手动 set CODEX_BIN=... 即可覆盖。
rem Codex 0.118+ note: src/codex.ts no longer passes --stdio (removed upstream; stdio is default).
rem Codex 0.118+ 注意：src/codex.ts 已不再传 --stdio（上游已移除该旗标，stdio 现为默认传输）。
setlocal
cd /d "%~dp0\..\zcode-chatgpt-bridge\src"
if not exist "%~dp0\..\logs" mkdir "%~dp0\..\logs"
if not defined BRIDGE_CWD set "BRIDGE_CWD=%USERPROFILE%\.local\share\zcode-chatgpt-bridge\workspace"
if not defined CODEX_BIN (
  for /f "delims=" %%F in ('dir /b /s "%APPDATA%\npm\node_modules\@openai\codex\codex.exe" "%APPDATA%\npm\node_modules\@openai\codex\node_modules\@openai\codex-win32-x64\vendor\*\bin\codex.exe" 2^>nul') do if not defined CODEX_BIN set "CODEX_BIN=%%F"
)
echo Starting zcode-chatgpt-bridge on 127.0.0.1:9099 ... (Ctrl+C to stop)
echo Bridge token file: %USERPROFILE%\.local\share\zcode-chatgpt-bridge\auth-token
node --experimental-strip-types main.ts serve >> "%~dp0\..\logs\chatgpt-bridge.log" 2>&1
