@echo off
rem zcode-chatgpt-bridge: ZCode -> local `codex app-server` (your own ChatGPT/Codex login)
rem ZCode provider baseUrl: http://127.0.0.1:9099/v1 , protocol openai-responses
rem Prerequisite: Codex installed and logged in (~\.codex\auth.json). The bridge copies that
rem login into an isolated home (~\.local\share\zcode-chatgpt-bridge\codex-home\).
rem Windows note: main.ts auto-install/service logic only supports macOS (launchctl) / Linux
rem (systemd). On Windows run serve via this script (or the watchdog in scripts\).
rem Node 22 spawn cannot exec npm .cmd shims, so CODEX_BIN must point at the native codex(.exe).
rem The auto-detect below finds it under %APPDATA%\npm\node_modules\@openai\codex\*\codex.exe;
rem override by setting CODEX_BIN beforehand if your install differs.
rem Codex 0.118+ note: src/codex.ts no longer passes --stdio (removed upstream; stdio is default).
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
