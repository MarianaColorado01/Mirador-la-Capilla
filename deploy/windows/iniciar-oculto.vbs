' Mirador La Capilla - arranca el servidor sin ninguna ventana.
' Lo usa la tarea programada. En Windows 11, "powershell -WindowStyle Hidden" puede abrirse
' como una ventana visible de Terminal, y si alguien la cierra se apaga el servidor. Con
' wscript y estilo 0 el proceso nace oculto y no aparece ninguna ventana que se pueda cerrar.
Set shell = CreateObject("WScript.Shell")
folder = CreateObject("Scripting.FileSystemObject").GetParentFolderName(WScript.ScriptFullName)
' True: espera a que termine, asi la tarea programada sigue "En ejecucion" mientras el servidor vive.
shell.Run "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File """ & folder & "\iniciar-servidor.ps1""", 0, True
