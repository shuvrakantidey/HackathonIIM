Option Explicit

Dim sh, fso, dir, nodeExe, chromeExe, url, i, ready

Set sh = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

dir = fso.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = dir
url = "http://localhost:3000"

Function IsServerUp(checkUrl)
  Dim http, sendErr, st, stErr
  IsServerUp = False
  On Error Resume Next
  Err.Clear
  Set http = CreateObject("MSXML2.ServerXMLHTTP.6.0")
  If Err.Number <> 0 Then
    Err.Clear
    Set http = CreateObject("MSXML2.ServerXMLHTTP")
  End If
  If Err.Number = 0 Then
    http.setTimeouts 1000, 1000, 1000, 1000
    http.Open "GET", checkUrl, False
    http.Send
    sendErr = Err.Number
    Err.Clear
    If sendErr = 0 Then
      st = 0
      st = http.Status
      stErr = Err.Number
      Err.Clear
      If stErr = 0 Then
        If st >= 200 Then
          If st < 500 Then IsServerUp = True
        End If
      End If
    End If
  End If
  Err.Clear
  On Error GoTo 0
End Function

Function FindFirstFile(paths)
  Dim p, expanded
  FindFirstFile = ""
  For Each p In paths
    expanded = sh.ExpandEnvironmentStrings(p)
    If fso.FileExists(expanded) Then
      FindFirstFile = expanded
      Exit Function
    End If
  Next
End Function

' 1. Start main Node.js backend if not already running
If Not IsServerUp("http://127.0.0.1:3000/api/scenarios") Then
  nodeExe = FindFirstFile(Array( _
    "C:\Program Files\nodejs\node.exe", _
    "C:\Program Files (x86)\nodejs\node.exe", _
    "%LOCALAPPDATA%\Programs\node\node.exe" _
  ))
  On Error Resume Next
  Err.Clear
  If nodeExe <> "" Then
    sh.Run """" & nodeExe & """ """ & fso.BuildPath(dir, "server.js") & """", 0, False
  Else
    sh.Run "node """ & fso.BuildPath(dir, "server.js") & """", 0, False
  End If
  If Err.Number <> 0 Then
    MsgBox "Could not start Node.js server (server.js)." & vbCrLf & "Error: " & Err.Description & vbCrLf & vbCrLf & "Make sure Node.js is installed.", vbCritical, "Saarthi AI"
    WScript.Quit 1
  End If
  On Error GoTo 0
End If

' 2. Start optional Python road detector bridge if not already running
If Not IsServerUp("http://127.0.0.1:8765/") Then
  On Error Resume Next
  Err.Clear
  sh.Run "py """ & fso.BuildPath(dir, "road_detector_server.py") & """", 0, False
  If Err.Number <> 0 Then
    Err.Clear
    sh.Run "python """ & fso.BuildPath(dir, "road_detector_server.py") & """", 0, False
  End If
  Err.Clear
  On Error GoTo 0
End If

' 3. Wait until the backend actually responds (up to ~12 seconds)
ready = False
For i = 1 To 24
  If IsServerUp("http://127.0.0.1:3000/api/scenarios") Then
    ready = True
    Exit For
  End If
  WScript.Sleep 500
Next

If Not ready Then
  MsgBox "Saarthi AI server did not respond on " & url & "." & vbCrLf & vbCrLf & "Try running Saarthi.bat to see the server error output.", vbExclamation, "Saarthi AI"
  WScript.Quit 1
End If

' 4. Launch Chrome (full path), or Edge, or default browser
chromeExe = FindFirstFile(Array( _
  "C:\Program Files\Google\Chrome\Application\chrome.exe", _
  "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe", _
  "%LOCALAPPDATA%\Google\Chrome\Application\chrome.exe", _
  "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe", _
  "C:\Program Files\Microsoft\Edge\Application\msedge.exe" _
))

On Error Resume Next
Err.Clear
If chromeExe <> "" Then
  sh.Run """" & chromeExe & """ --app=" & url, 1, False
Else
  sh.Run url, 1, False
End If
If Err.Number <> 0 Then
  MsgBox "Server is running at " & url & ", but the browser could not be opened automatically." & vbCrLf & "Error: " & Err.Description, vbExclamation, "Saarthi AI"
End If
On Error GoTo 0