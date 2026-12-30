n="JG Studio Live Wallpaper"; ls dist
defaults write app.flowpaper.FlowPaper hasLaunched -bool true
defaults write app.flowpaper.FlowPaper settings -data "$(printf '{"defaultWallpaper":"scene:sunset"}' | xxd -p | tr -d '\n')"
mkdir -p ~/Library/Application\ Support/FlowPaper/Videos; echo x > ~/Library/Application\ Support/FlowPaper/Videos/old.mp4
hdiutil attach dist/*.dmg -mountpoint /tmp/m -quiet; ls /tmp/m; ditto "/tmp/m/$n.app" "/Applications/$n.app"; hdiutil detach /tmp/m -quiet
open "/Applications/$n.app"; sleep 12; mkdir -p s; screencapture -x s/1.png
cat > /tmp/c.swift <<'X'
import CoreGraphics
import Foundation
let p=CGPoint(x:Double(CommandLine.arguments[1])!,y:Double(CommandLine.arguments[2])!)
for t in [CGEventType.mouseMoved,.leftMouseDown,.leftMouseUp]{CGEvent(mouseEventSource:nil,mouseType:t,mouseCursorPosition:p,mouseButton:.left)!.post(tap:.cghidEventTap);usleep(200000)}
X
osascript -e 'tell application "System Events" to tell process "JGLiveWallpaper" to get {position, size} of window 1'
osascript -e 'tell application "System Events" to tell process "JGLiveWallpaper" to get {position, size, name} of every UI element of scroll area 1 of group 1 of window 1' | cut -c1-900
sleep 3; screencapture -x s/2.png; pgrep -l JGLive
find ~/Library/Application\ Support/FlowPaper ~/Library/Application\ Support/JG*; defaults read io.github.jgstudio-tw.LiveWallpaper
for f in s/*.png; do sips -s format jpeg -Z 1000 $f --out s/t.jpg >/dev/null; base64 -i s/t.jpg | tr -d '\n' | fold -w 4000 | sed "s#^#IMG|mac$(basename $f .png)|#"; echo; done
