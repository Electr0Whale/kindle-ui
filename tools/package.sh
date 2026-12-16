#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."
python3 tools/icons.py
for file in kindleui.koplugin/{,*/}*.lua; do luajit -b "$file" /dev/null; done
archive=$(mktemp -d)
trap 'rm -f "$archive/package.zip"; rmdir "$archive"' EXIT
zip -q -r "$archive/package.zip" kindleui.koplugin
unzip -tq "$archive/package.zip"
mv "$archive/package.zip" KindleUI-PW5.zip
