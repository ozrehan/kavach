#!/usr/bin/env bash
set -e
if [ ! -d "$HOME/flutter" ]; then
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$HOME/flutter"
fi
export PATH="$HOME/flutter/bin:$PATH"
flutter config --enable-web
cd kavach_flutter
flutter pub get
# Self-host CanvasKit: CDN (gstatic) fetch failure/slowness left the
# deployed app with a blank body on user networks.
flutter build web --release --no-web-resources-cdn
