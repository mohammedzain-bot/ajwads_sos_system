#!/usr/bin/env bash
set -e

if [ ! -d "_flutter_sdk" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1 _flutter_sdk
fi

export PATH="$PWD/_flutter_sdk/bin:$PATH"

flutter --version
flutter config --enable-web
flutter pub get
flutter build web --release
