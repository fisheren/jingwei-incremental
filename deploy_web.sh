#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
BUILD_DIR="$PROJECT_DIR/build/web"

echo "[1/3] 正在导入资产并导出 Godot Web 版本..."
mkdir -p "$BUILD_DIR"
"$GODOT_BIN" --headless --path "$PROJECT_DIR" --import >/dev/null
"$GODOT_BIN" --headless --path "$PROJECT_DIR" --export-release "Web" "$BUILD_DIR/index.html"

# Prevent GitHub Pages Jekyll from ignoring files starting with underscore
touch "$BUILD_DIR/.nojekyll"

echo "[2/3] 正在发布到 GitHub Pages (gh-pages 分支)..."
REMOTE_URL="$(git -C "$PROJECT_DIR" remote get-url origin)"
TMP_DEPLOY="$(mktemp -d)"
trap 'rm -rf "$TMP_DEPLOY"' EXIT

cp -R "$BUILD_DIR/." "$TMP_DEPLOY/"
git -C "$TMP_DEPLOY" init -b gh-pages >/dev/null
git -C "$TMP_DEPLOY" add -A
git -C "$TMP_DEPLOY" commit -m "Deploy Web build ($(date '+%Y-%m-%d %H:%M:%S'))" >/dev/null
git -C "$TMP_DEPLOY" remote add origin "$REMOTE_URL"
git -C "$TMP_DEPLOY" push --force origin gh-pages

echo "[3/3] 发布完成！朋友刷新以下网页即可玩到最新版："
echo "https://fisheren.github.io/jingwei-incremental/"
