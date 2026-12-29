# Starts ROGUE DUELING for PCs without a picture, lets it play a duel by itself (--autoplay), and fails when it does not
# get through a few of the duel's questions, when a script fails, when its rules engine outlives it, or when it does not
# close.
#   tools/godot/pc/try_app.ps1 FOLDER_OF_THE_APP
$ErrorActionPreference = "Stop"
$limit = 180 # seconds
$wantedAnswers = 12
$closeLimit = 60 # seconds, its start included
$log = Join-Path $PWD "app.log"
$program = Join-Path (Resolve-Path $args[0]) "ROGUE-DUELING.exe"

function Count-Answers {
  if (-not (Test-Path $log)) { return 0 }
  @(Select-String -Path $log -Pattern "DUEL plays").Count
}

$game = Start-Process $program "--headless --log-file `"$log`" -- --autoplay" -PassThru
$clock = [Diagnostics.Stopwatch]::StartNew()
while ((Count-Answers) -lt $wantedAnswers -and $clock.Elapsed.TotalSeconds -lt $limit) { Start-Sleep 2 }
$answers = Count-Answers
"$answers answers after $([int]$clock.Elapsed.TotalSeconds)s"
Get-Content $log | Select-Object -First 40
Get-ChildItem $env:APPDATA -Filter "ROGUE*" | ForEach-Object { "Saves are kept in $($_.FullName)" }
$game | Stop-Process
$game.WaitForExit()

$game = Start-Process $program "--headless -- --close" -PassThru
$clock.Restart()
$closed = $game.WaitForExit($closeLimit * 1000)
"closed by itself: $closed, $([int]$clock.Elapsed.TotalSeconds)s after its start"
if (-not $closed) { $game | Stop-Process }
Start-Sleep 3
$left = @(Get-Process node -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "*ROGUE-DUELING*" })
"$($left.Count) rules engines left behind"
$broken = @(Select-String -Path $log -Pattern "SCRIPT ERROR").Count
"$broken script errors"
if ($answers -lt $wantedAnswers -or $left.Count -or $broken -or -not $closed) { exit 1 }
