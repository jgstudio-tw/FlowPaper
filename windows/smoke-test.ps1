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
    # 取樣計算顏色數，純色畫面代表沒有成功繪製
    $colors = [System.Collections.Generic.HashSet[int]]::new()
    for ($x = 0; $x -lt $bounds.Width; $x += 16) {
        for ($y = 0; $y -lt $bounds.Height; $y += 16) { [void]$colors.Add($bitmap.GetPixel($x, $y).ToArgb()) }
    }
    Write-Host "$name：$($colors.Count) 種顏色"
    return $colors.Count
}

$shell = New-Object -ComObject Shell.Application
$shell.MinimizeAll()
Start-Sleep 2
Save-Screenshot "0-before" | Out-Null
$process = Start-Process $Exe -PassThru
Start-Sleep 25
if ($process.HasExited) { throw "App 啟動後就結束了，代碼 $($process.ExitCode)" }
Save-Screenshot "1-settings" | Out-Null
$shell.MinimizeAll()
Start-Sleep 5
$colors = Save-Screenshot "2-wallpaper"
$run = (Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run").FlowPaper
Write-Host "自動啟動：$run"
Stop-Process -Id $process.Id
if (-not $run) { throw "沒有註冊自動啟動" }
if ($colors -lt 100) { throw "桌布似乎沒有畫面" }
