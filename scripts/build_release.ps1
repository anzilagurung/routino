# Release APK build wrapper.
#
# `flutter build apk --release` alone fails on Routino because the Dart
# icon-tree-shaker rejects 5 non-const `IconData(...)` sites — the ones
# that render user-selectable category icons whose codepoints are loaded
# from Firestore at runtime. The tree-shaker can't be disabled via
# gradle.properties for CLI-invoked builds (only for raw ./gradlew
# assembleRelease), so we must pass --no-tree-shake-icons on the CLI.
#
# Usage:
#     .\scripts\build_release.ps1
#
# See README.md → "Release build notes" for background.

$ErrorActionPreference = "Stop"

Write-Host "Building release APK (icon tree-shaking disabled)..." -ForegroundColor Cyan
flutter build apk --release --no-tree-shake-icons

if ($LASTEXITCODE -ne 0) {
    Write-Host "Build failed with exit code $LASTEXITCODE" -ForegroundColor Red
    exit $LASTEXITCODE
}

$apk = "build\app\outputs\flutter-apk\app-release.apk"
if (Test-Path $apk) {
    $size = (Get-Item $apk).Length / 1MB
    Write-Host ("Built {0} ({1:N1} MB)" -f $apk, $size) -ForegroundColor Green
}
