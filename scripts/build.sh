#!/bin/bash
# Builds build/Aura.app and registers its Services with macOS.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release
APP="$PWD/build/Aura.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c release --show-bin-path)/Aura" "$APP/Contents/MacOS/Aura"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$APP"

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP"
/System/Library/CoreServices/pbs -update
echo "Built and registered $APP"
