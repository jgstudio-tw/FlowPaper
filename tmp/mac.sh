n="JG Studio Live Wallpaper"; ls dist
defaults write app.flowpaper.FlowPaper hasLaunched -bool true
defaults write app.flowpaper.FlowPaper settings -data "$(printf '{"defaultWallpaper":"scene:sunset"}' | xxd -p | tr -d '\n')"
mkdir -p ~/Library/Application\ Support/FlowPaper/Videos; echo x > ~/Library/Application\ Support/FlowPaper/Videos/old.mp4
hdiutil attach dist/*.dmg -mountpoint /tmp/m -quiet; ls /tmp/m; ditto "/tmp/m/$n.app" "/Applications/$n.app"; hdiutil detach /tmp/m -quiet
open "/Applications/$n.app"; sleep 12; mkdir -p s; screencapture -x s/1.png
osascript -e 'tell application "System Events" to tell process "JGLiveWallpaper" to click button 1 of window 1' || true
sleep 3; screencapture -x s/2.png; pgrep -l JGLive
find ~/Library/Application\ Support/FlowPaper ~/Library/Application\ Support/JG*; defaults read io.github.jgstudio-tw.LiveWallpaper
for f in s/*.png; do sips -s format jpeg -Z 1000 $f --out s/t.jpg >/dev/null; base64 -i s/t.jpg | tr -d '\n' | fold -w 4000 | sed "s#^#IMG|mac$(basename $f .png)|#"; echo; done
