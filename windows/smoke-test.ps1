# 在真正的 Windows 桌面上啟動 App 並擷圖，確認桌布與設定視窗都有畫面。
param([Parameter(Mandatory)][string]$Exe, [string]$Output = "screenshots")
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force $Output | Out-Null
$Output = (Resolve-Path $Output).Path
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

function Save-Screenshot($name) {
    $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bitmap = [System.Drawing.Bitmap]::new($bounds.Width, $bounds.Height)
    $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
    $graphics.CopyFromScreen($bounds.Location, [System.Drawing.Point]::Empty, $bounds.Size)
    $bitmap.Save("$Output/$name.png")
    $samples = [System.Collections.Generic.List[int]]::new()
    for ($x = 0; $x -lt $bounds.Width; $x += 16) {
        for ($y = 0; $y -lt $bounds.Height; $y += 16) { $samples.Add($bitmap.GetPixel($x, $y).ToArgb()) }
    }
    return , $samples
}

# 兩張擷圖中不同取樣點的比例
function Compare-Screenshots($a, $b) {
    $changed = 0
    for ($i = 0; $i -lt $a.Count; $i++) { if ($a[$i] -ne $b[$i]) { $changed++ } }
    return $changed / $a.Count
}

# 模擬裝過 1.2 以前的版本（FlowPaper），第一次執行後資料應轉移過來
$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\FlowPaper\Videos" | Out-Null
Set-Content "$env:LOCALAPPDATA\FlowPaper\Videos\old.mp4" "old"
New-Item "HKCU:\Software\FlowPaper" -Force | Out-Null
if (-not (Test-Path $runKey)) { New-Item $runKey | Out-Null }
Set-ItemProperty $runKey FlowPaper "old.exe"

$shell = New-Object -ComObject Shell.Application
$shell.MinimizeAll()
Start-Sleep 2
$before = Save-Screenshot "0-before"
$process = Start-Process $Exe -PassThru
Start-Sleep 25
if ($process.HasExited) { throw "App 啟動後就結束了，代碼 $($process.ExitCode)" }
Save-Screenshot "1-settings" | Out-Null
$shell.MinimizeAll()
Start-Sleep 5
# 測試機第一次載入瀏覽器元件的時間差很多，等到桌布出現（最多 60 秒）
for ($waited = 0; $waited -le 60; $waited += 3) {
    $first = Save-Screenshot "2-wallpaper"
    $colors = [System.Collections.Generic.HashSet[int]]::new($first).Count
    Write-Host "等待 $waited 秒：顏色數 $colors"
    if ($colors -ge 100) { break }
    Copy-Item "$Output/2-wallpaper.png" "$Output/2-loading-$waited.png"
    Start-Sleep 3
}
Start-Sleep 3
$second = Save-Screenshot "3-wallpaper-later"
$replaced = Compare-Screenshots $before $first
$moving = Compare-Screenshots $first $second
Write-Host "取代原桌布：$($replaced.ToString('P0'))，3 秒後變化：$($moving.ToString('P0'))，顏色數：$colors"
$run = (Get-ItemProperty $runKey).JGLiveWallpaper
$migrated = (Test-Path "$env:LOCALAPPDATA\JG Studio Live Wallpaper\Videos\old.mp4") -and -not (Get-ItemProperty $runKey).FlowPaper
Write-Host "舊版資料已轉移：$migrated"
Write-Host "自動啟動：$run"
Stop-Process -Id $process.Id

# 背景啟動時不顯示視窗；再次執行時應由原本的程序顯示設定
Start-Sleep 2
$process = Start-Process $Exe -ArgumentList "--background" -PassThru
Start-Sleep 8
$process.Refresh()
$quiet = $process.MainWindowHandle -eq 0
Start-Process $Exe -Wait
Start-Sleep 6
$process.Refresh()
$shown = $process.MainWindowHandle -ne 0
Save-Screenshot "4-second-launch" | Out-Null
Write-Host "背景啟動不顯示視窗：$quiet，再次執行顯示設定：$shown"
Stop-Process -Id $process.Id

if (-not $quiet) { throw "背景啟動時不應顯示視窗" }
if (-not $shown) { throw "再次執行時沒有顯示設定" }
if (-not $run) { throw "沒有註冊自動啟動" }
if ($replaced -lt 0.6 -or $colors -lt 100) { throw "桌布沒有顯示在桌面上" }
if ($moving -lt 0.05) { throw "桌布沒有在動" }
if (-not $migrated) { throw "舊版資料沒有轉移" }
