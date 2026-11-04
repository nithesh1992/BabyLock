#!/bin/zsh
# Builds BabyLock.app (with its icon) and installs it to ~/Applications.
set -euo pipefail
cd "${0:A:h}"
app=build/BabyLock.app
rm -rf build && mkdir -p $app/Contents/{MacOS,Resources} build/AppIcon.iconset
cp Info.plist $app/Contents/

# Icon: render the 1024px artwork, downscale into an iconset, pack as .icns.
xcrun swiftc -O Sources/Art.swift Tools/render-icon/main.swift -o build/render-icon
build/render-icon build/AppIcon.png
for s in 16 32 128 256 512; do
  sips -z $s $s build/AppIcon.png --out build/AppIcon.iconset/icon_${s}x${s}.png >/dev/null
  sips -z $((s * 2)) $((s * 2)) build/AppIcon.png --out build/AppIcon.iconset/icon_${s}x${s}@2x.png >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o $app/Contents/Resources/AppIcon.icns

xcrun swiftc -O -swift-version 5 Sources/*.swift -o $app/Contents/MacOS/BabyLock
# Pin the designated requirement to the bundle id so the Accessibility grant survives rebuilds
# (the ad-hoc default is the binary's hash, which changes every build).
codesign --force --sign - -r '=designated => identifier "com.nithesh.babylock"' $app
mkdir -p ~/Applications && rm -rf ~/Applications/BabyLock.app && cp -R $app ~/Applications/
echo "Installed ~/Applications/BabyLock.app"
