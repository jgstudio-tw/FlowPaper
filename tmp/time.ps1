Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Remove-Item screenshots/*; $e=(Get-Item dist/*.exe).FullName
function Shot($n){$b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds;$m=[System.Drawing.Bitmap]::new($b.Width,$b.Height);[System.Drawing.Graphics]::FromImage($m).CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size);$m.Save("$pwd/screenshots/$n.png"); $c=$m.GetPixel($b.Width/2,$b.Height/2); Write-Host "取代 $n center $c cpu $((Get-Counter '\Processor(_Total)\% Processor Time').CounterSamples[0].CookedValue)"}
foreach($mode in 'direct','second'){
 if($mode -eq 'direct'){$p=Start-Process $e -PassThru}else{$p=Start-Process $e -ArgumentList '--background' -PassThru;Start-Sleep 8;Start-Process $e -Wait}
 $w=[Diagnostics.Stopwatch]::StartNew()
 foreach($t in 3,6,10,16,25){while($w.Elapsed.TotalSeconds -lt $t){Start-Sleep -Milliseconds 100};Shot "$mode-$('{0:d2}' -f $t)"}
 Stop-Process $p.Id;Start-Sleep 3}
Get-Content "$env:LOCALAPPDATA\JG Studio Live Wallpaper\error.log" -ErrorAction Ignore | Select -First 20 | %{"取代 log $_"}
