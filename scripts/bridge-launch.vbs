' Launch zcode-chatgpt-bridge wrapper fully hidden and detached (no window, no taskbar icon).
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
CreateObject("WScript.Shell").Run """" & dir & "\start-chatgpt-bridge.cmd""", 0, False
