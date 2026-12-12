' Launch zcode-chatgpt-bridge wrapper fully hidden and detached (no window, no taskbar icon).
' 在后台隐藏启动 zcode-chatgpt-bridge（无窗口、无任务栏图标）。
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
CreateObject("WScript.Shell").Run """" & dir & "\start-chatgpt-bridge.cmd""", 0, False
