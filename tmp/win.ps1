Add-Type -AssemblyName System.Drawing
(Get-Item dist/*.exe).VersionInfo | Select ProductName,CompanyName,ProductVersion,FileDescription | Format-List
foreach($f in Get-ChildItem screenshots/*.png){ $i=[System.Drawing.Image]::FromFile($f.FullName);$t=[System.Drawing.Bitmap]::new($i,800,[int](800*$i.Height/$i.Width));$s=[IO.MemoryStream]::new();$t.Save($s,[System.Drawing.Imaging.ImageFormat]::Jpeg);$x=[Convert]::ToBase64String($s.ToArray());for($k=0;$k -lt $x.Length;$k+=4000){Write-Host "IMG|$($f.BaseName)|$($x.Substring($k,[Math]::Min(4000,$x.Length-$k)))"}}
