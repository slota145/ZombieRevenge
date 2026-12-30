#!/usr/bin/env bash
# Screenshots of the menu (tools/screenshot.gd) on Linux without a monitor (Xvfb + software Vulkan).
# Usage: tools/screenshot.sh [output folder] [size] [battle]     (default: build/screenshots, 1280x720; a phone: 1600x720;
# battle: the first battle, tools/battle_shot.gd, instead of the menu and the horde)
set -euo pipefail
project="$(cd "$(dirname "$0")/.." && pwd)"
out="$(realpath -m "${1:-$project/build/screenshots}")"
size="${2:-1280x720}"
script="screenshot"
[[ "${3:-}" == "battle" ]] && script="battle_shot"
mkdir -p "$out"
[[ -f /opt/lavapipe/lvp_icd.json ]] && export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
timeout 90 xvfb-run -a -s "-screen 0 ${size}x24" godot --path "$project" --resolution "$size" --audio-driver Dummy \
    -s "res://tools/$script.gd" -- "$out" --touch 2>&1 | grep -E "saved|ERROR|error|at:" || true
