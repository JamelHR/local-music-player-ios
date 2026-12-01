#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

PROJECT="LocalMusicPlayer.xcodeproj"
SCHEME="LocalMusicPlayer"
CONFIG="Release"
BUILD_DIR="build"
ARCHIVE="$BUILD_DIR/LocalMusicPlayer.xcarchive"
TEAM="${DEVELOPMENT_TEAM:-}"

echo "==> 清理旧构建"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

echo "==> 归档 $SCHEME"
if [ -n "$TEAM" ]; then
  echo "使用签名团队: $TEAM"
  xcodebuild \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration "$CONFIG" \
    -destination 'generic/platform=iOS' \
    -archivePath "$ARCHIVE" \
    DEVELOPMENT_TEAM="$TEAM" \
    CODE_SIGNING_ALLOWED=YES \
    clean archive
else
  echo "未设置 DEVELOPMENT_TEAM，生成未签名 IPA（可用 AltStore / Sideloadly 等重签名安装）"
  xcodebuild \
    -project "$PROJECT" \
    -scheme "$SCHEME" \
    -configuration "$CONFIG" \
    -destination 'generic/platform=iOS' \
    -archivePath "$ARCHIVE" \
    CODE_SIGNING_ALLOWED=NO \
    clean archive
fi

APP_PATH="$ARCHIVE/Products/Applications/LocalMusicPlayer.app"
if [ ! -d "$APP_PATH" ]; then
  echo "错误：找不到构建产物 $APP_PATH" >&2
  exit 1
fi

echo "==> 生成 IPA"
if [ -n "$TEAM" ]; then
  sed "s/YOUR_TEAM_ID/$TEAM/g" ExportOptions.plist > "$BUILD_DIR/ExportOptions.generated.plist"
  xcodebuild \
    -exportArchive \
    -archivePath "$ARCHIVE" \
    -exportPath "$BUILD_DIR/export" \
    -exportOptionsPlist "$BUILD_DIR/ExportOptions.generated.plist" \
    -allowProvisioningUpdates
  echo "完成：$BUILD_DIR/export/LocalMusicPlayer.ipa"
else
  mkdir -p "$BUILD_DIR/Payload"
  cp -R "$APP_PATH" "$BUILD_DIR/Payload/LocalMusicPlayer.app"
  (
    cd "$BUILD_DIR"
    rm -f LocalMusicPlayer.ipa
    zip -qry LocalMusicPlayer.ipa Payload
  )
  echo "完成：$BUILD_DIR/LocalMusicPlayer.ipa"
fi

echo "==> 所有产物在 $BUILD_DIR 目录"
