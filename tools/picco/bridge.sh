#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/../.." && pwd)"
patch="${1:-$root/../crosspoint-picco-dnd}"
firmware="${2:-$patch/work/crosspoint-reader}"
json="${3:-$firmware/.pio/libdeps/picco/ArduinoJson/src}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cp "$firmware"/src/activities/network/Picco{Frames.h,Book.h,Layout.h,Receipt.h,SheetActivity.cpp,SheetActivity.h} "$tmp/"
if [[ -f "$firmware/src/activities/network/PiccoDisplay.h" ]]; then cp "$firmware/src/activities/network/PiccoDisplay.h" "$tmp/"; fi
mkdir "$tmp/activities" "$tmp/components"
touch "$tmp"/{GfxRenderer,fontIds,BoardConfig,PiccoBle,HalStorage,I18n,Memory,esp_random,esp_rom_crc,components/UITheme,activities/UiListActivity}.h
c++ -std=c++20 -Wall -Wextra -I"$tmp" -I"$patch/test" -I"$json" "$root/tools/picco/reader.cpp" -o "$tmp/reader"
cd "$root"
PICCO_TEST_READER="$tmp/reader" flutter test tools/picco/bridge_test.dart --no-pub -r expanded
