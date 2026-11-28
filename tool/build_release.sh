#!/usr/bin/env bash
# Build a release APK with a clean generated plugin registrant.
#
# A debug build registers dev-only plugins (notably integration_test). If a
# release build then reuses that registrant while Gradle excludes dev plugin
# projects, compilation fails with:
#   package dev.flutter.plugins.integration_test does not exist
# Removing the generated file forces Flutter to regenerate it for the release
# configuration. It is a build artifact and is safe to delete.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -f android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java
exec flutter build apk --release "$@"
