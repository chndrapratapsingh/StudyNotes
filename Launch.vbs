Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
p = fs.BuildPath(fs.GetParentFolderName(WScript.ScriptFullName), "Tracker.ps1")
sh.Run "powershell.exe -NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File " & Chr(34) & p & Chr(34), 0, False
