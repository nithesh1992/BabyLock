#!/bin/zsh
# Builds BabyLock.app (with its procedurally rendered icon) and installs it to ~/Applications.
# Pass --no-install to build build/BabyLock.app without copying to ~/Applications.
set -euo pipefail
cd "${0:A:h}"

install_app=true
if [[ "${1:-}" == "--no-install" ]]; then
  install_app=false
fi

app="build/BabyLock.app"
rm -rf build
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "build/AppIcon.iconset"
cp Info.plist "$app/Contents/"

# Build release executables via Swift Package Manager.
swift build -c release --product RenderIcon
swift build -c release --product BabyLock
bin_dir="$(swift build -c release --show-bin-path)"

# Render the 1024px procedural artwork, downscale into an iconset, and pack as .icns.
"$bin_dir/RenderIcon" "build/AppIcon.png"
for s in 16 32 128 256 512; do
  sips -z "$s" "$s" "build/AppIcon.png" --out "build/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) "build/AppIcon.png" --out "build/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "build/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"

cp "$bin_dir/BabyLock" "$app/Contents/MacOS/BabyLock"

# Pin the designated requirement to the bundle id so the Accessibility grant survives rebuilds
# (the ad-hoc default pins to the binary's cdhash, which changes every build).
codesign --force --sign - -r '=designated => identifier "com.nithesh.babylock"' "$app"

if [[ "$install_app" == true ]]; then
  mkdir -p ~/Applications
  rm -rf ~/Applications/BabyLock.app
  cp -R "$app" ~/Applications/
  echo "Installed ~/Applications/BabyLock.app"
else
  echo "Built $app"
fi
