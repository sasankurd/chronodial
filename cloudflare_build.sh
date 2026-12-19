#!/usr/bin/env bash
# Build script for Cloudflare Pages.
# Cloudflare settings:  Build command: bash cloudflare_build.sh   Output directory: build/web
set -euo pipefail

if [ -d flutter ]; then
  (cd flutter && git pull --ff-only)
else
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git
fi
export PATH="$PWD/flutter/bin:$PATH"

flutter --version
flutter config --enable-web
# Generate the web/ folder (not committed), then build.
flutter create . --platforms=web --project-name chronodial
flutter pub get
flutter build web --release
